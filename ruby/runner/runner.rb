#!/usr/bin/env ruby
# frozen_string_literal: true

# JP Hikari Kit Ruby 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
#
# 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
# 「ERR<TAB>!エラー<TAB>メッセージ」を返す。標準ライブラリだけ・Ruby 3.0 以上。
# lib/hikarikit/ にないモジュール（組み立てで外されたもの）の関数は !PROTOCOL で断る。
#
# 使い方: ruby runner/runner.rb          （ruby/ フォルダの中から。どこからでも可）

require 'date'
require 'set'
require_relative 'tables_a'
require_relative 'tables_b'

LIB_DIR = File.expand_path('../lib', __dir__)
$LOAD_PATH.unshift(LIB_DIR) unless $LOAD_PATH.include?(LIB_DIR)

module HikariKitRunner
  VERSION = '1.0.0'
  NULL = '!NULL'

  class ProtocolError < StandardError; end

  # 実行役が自分で返すエラー（表記 code は !INVALID など）
  class Err < StandardError
    attr_reader :code

    def initialize(code, message = '', error_code = nil)
      super(error_code.nil? ? message : "[#{error_code}] #{message}")
      @code = code
    end
  end

  # ---------------------------------------------------------------------------
  # 値の読み書き（docs/runner-protocol.md「値の書き方」）
  # ---------------------------------------------------------------------------

  module_function

  # 文字列の \t \n \r \\ をもどす（ほかの「\」はそのまま）
  def unescape(s)
    return s unless s.include?('\\')

    s.gsub(/\\([tnr\\])/) { { 't' => "\t", 'n' => "\n", 'r' => "\r", '\\' => '\\' }[Regexp.last_match(1)] }
  end

  def escape(s)
    s.gsub('\\', '\\\\\\\\').gsub("\t", '\\t').gsub("\n", '\\n').gsub("\r", '\\r')
  end

  # 表・リスト用: 「\」で始まる 2 文字（\; \| \\）を 1 つとして区切る。要素の「\」はまだ外さない。
  # 1 文字ずつ s[i] で引くと UTF-8 の文字列では文字数の 2 乗に伸びるので、each_char で 1 回なめる（比例）。
  def split_unescaped(s, sep)
    parts = []
    cur = +''
    esc = false
    s.each_char do |c|
      if esc
        cur << '\\' << c
        esc = false
      elsif c == '\\'
        esc = true
      elsif c == sep
        parts << cur
        cur = +''
      else
        cur << c
      end
    end
    cur << '\\' if esc
    parts << cur
    parts
  end

  CELL_UNESC = { ';' => ';', '|' => '|', '\\' => '\\', 't' => "\t", 'n' => "\n", 'r' => "\r" }.freeze

  def cell_unescape(s)
    return s unless s.include?('\\')

    s.gsub(/\\([;|\\tnr])/) { CELL_UNESC[Regexp.last_match(1)] }
  end

  def cell_escape(s)
    s.gsub('\\', '\\\\\\\\').gsub(';', '\\;').gsub('|', '\\|').gsub("\t", '\\t').gsub("\n", '\\n').gsub("\r", '\\r')
  end

  def parse_table(s)
    return [] if s.empty?

    split_unescaped(s, ';').map { |r| split_unescaped(r, '|').map { |c| cell_unescape(c) } }
  end

  def format_table(rows)
    rows.map { |r| r.map { |c| cell_escape(c.to_s) }.join('|') }.join(';')
  end

  # 数字は ASCII の 0〜9 だけ（docs/boundary-rules.md の 2）
  DATE_RE = /\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/.freeze
  INT_RE = /\A-?[0-9]+\z/.freeze
  # int は 32 ビット、long・enum は…Python の手本と同じ限度（外は !PROTOCOL）
  INT_LIMITS = { 'int' => 1 << 31, 'long' => 1 << 63, 'enum' => 1 << 31 }.freeze
  HEX_RE = /\A(?:[0-9a-f]{2})*\z/.freeze

  # 型 t（int long string bool date enum bytes table list:型）の文字列を値にする
  def parse_value(t, s)
    if t.start_with?('list:')
      return [] if s.empty?

      return split_unescaped(s, '|').map { |x| parse_value(t[5..], cell_unescape(x)) }
    end
    case t
    when 'int', 'long', 'enum'
      raise ProtocolError, "整数ではありません: #{s}" unless INT_RE.match?(s)

      v = s.to_i
      lim = INT_LIMITS[t]
      raise ProtocolError, "整数の範囲を超えています: #{s}" unless v >= -lim && v < lim

      v
    when 'string'
      unescape(s)
    when 'bool'
      raise ProtocolError, "true / false ではありません: #{s}" unless %w[true false].include?(s)

      s == 'true'
    when 'date'
      raise ProtocolError, "日付（YYYY-MM-DD）ではありません: #{s}" unless DATE_RE.match?(s)

      # 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
      y = s[0, 4].to_i
      m = s[5, 2].to_i
      d = s[8, 2].to_i
      raise Err.new('!INVALID', "存在しない日付です: #{s}", 'HK-COM-0002') if y < 1 || !Date.valid_civil?(y, m, d, Date::GREGORIAN)

      Date.new(y, m, d, Date::GREGORIAN)
    when 'bytes'
      raise ProtocolError, '16 進ではありません' unless HEX_RE.match?(s)

      [s].pack('H*')
    when 'table'
      parse_table(s)
    else
      raise ProtocolError, "知らない型: #{t}"
    end
  end

  def format_value(t, v)
    return NULL if v.nil?
    return v.map { |x| format_value(t[5..], x) }.join('|') if t.start_with?('list:')

    case t
    when 'int', 'long', 'enum' then v.to_s
    when 'string' then escape(v.to_s)
    when 'bool' then v ? 'true' : 'false'
    when 'date' then v.iso8601
    when 'bytes' then v.unpack1('H*')
    when 'table' then format_table(v)
    else raise ProtocolError, "知らない型: #{t}"
    end
  end

  # ---------------------------------------------------------------------------
  # 関数の表: id => [引数の型の並び, 戻り値の型, 呼び出し]。型の末尾 ? は省略可。
  # ---------------------------------------------------------------------------

  # 番号から列挙の値を探す。無ければ INVALID。
  def enum_of(pairs, code)
    pairs.each { |key, val| return val if key == code }
    raise Err.new('!INVALID', "列挙の番号が不正です: #{code}", 'HK-COM-0001')
  end

  def dates_table
    d = HikariKit::Dates
    styles = d::Wareki::STYLES.each_with_index.map { |s, i| [i, s] }
    cal = ->(flags, closed) { d::BusinessCalendar.of(flags).with_closed_days(closed) }
    adj = ->(code) { d::Adjust.of_code(code) }
    {
      'dates.wareki.format' => ['date enum', 'string', ->(x, s) { d::Wareki.format(x, enum_of(styles, s)) }],
      'dates.wareki.parse' => ['string', 'date', ->(t) { d::Wareki.parse(t) }],
      'dates.holidays.name_of' => ['date', 'string', ->(x) { d::Holidays.name_of(x) }],
      'dates.holidays.is_holiday' => ['date', 'bool', ->(x) { d::Holidays.holiday?(x) }],
      'dates.business_calendar.is_business_day' => [
        'date int list:date', 'bool', ->(x, f, c) { cal.call(f, c).business_day?(x) }
      ],
      'dates.business_calendar.add_business_days' => [
        'date int int list:date', 'date', ->(x, n, f, c) { cal.call(f, c).add_business_days(x, n) }
      ],
      'dates.business_calendar.adjust' => [
        'date enum int list:date', 'date', ->(x, m, f, c) { cal.call(f, c).adjust(x, adj.call(m)) }
      ],
      'dates.business_calendar.count_business_days' => [
        'date date int list:date', 'int', ->(a, b, f, c) { cal.call(f, c).count_business_days(a, b) }
      ],
      'dates.business_calendar.payment_date' => [
        'date int int int enum int list:date', 'date',
        ->(x, cl, ma, pd, m, f, c) { cal.call(f, c).payment_date(x, cl, ma, pd, adj.call(m)) }
      ],
      'dates.business_calendar.nth_business_day_of_month' => [
        'int int int int list:date', 'date', ->(y, m, n, f, c) { cal.call(f, c).nth_business_day_of_month(y, m, n) }
      ],
      'dates.ages.age' => ['date date', 'int', ->(b, o) { d::Ages.age(b, o) }],
      'dates.ages.school_entry_year' => ['date', 'int', ->(b) { d::Ages.school_entry_year(b) }]
    }
  end

  def text_table
    t = HikariKit::Text
    {
      'text.kana.to_hankaku' => ['string int', 'string', ->(s, f) { t::Kana.to_hankaku(s, f) }],
      'text.kana.to_zenkaku' => ['string int', 'string', ->(s, f) { t::Kana.to_zenkaku(s, f) }],
      'text.kana.hiragana_to_katakana' => ['string', 'string', ->(s) { t::Kana.hiragana_to_katakana(s) }],
      'text.kana.katakana_to_hiragana' => ['string', 'string', ->(s) { t::Kana.katakana_to_hiragana(s) }],
      'text.zengin.to_zengin' => ['string bool', 'string', ->(s, e) { t::Zengin.to_zengin(s, e) }],
      'text.zengin.to_zengin_bytes' => ['string bool', 'bytes', ->(s, e) { t::Zengin.to_zengin_bytes(s, e) }],
      'text.zengin.account_name' => ['string bool', 'string', ->(s, e) { t::Zengin.account_name(s, e) }],
      'text.cp932.find_non_cp932' => ['string', 'int', ->(s) { t::Cp932.find_non_cp932(s) }],
      'text.cp932.is_cp932' => ['string', 'bool', ->(s) { t::Cp932.cp932?(s) }],
      'text.cp932.to_cp932_safe' => ['string', 'string', ->(s) { t::Cp932.to_cp932_safe(s) }]
    }
  end

  def number_table
    c = HikariKit::Number::CheckDigits
    p = HikariKit::Number::PhoneNumbers
    k = HikariKit::Number::PublicCodes
    {
      'number.check_digits.is_valid_my_number' => ['string', 'bool', ->(s) { c.valid_my_number?(s) }],
      'number.check_digits.is_valid_corporate_number' => ['string', 'bool', ->(s) { c.valid_corporate_number?(s) }],
      'number.check_digits.is_valid_invoice_number' => ['string', 'bool', ->(s) { c.valid_invoice_number?(s) }],
      'number.check_digits.is_valid_gtin' => ['string', 'bool', ->(s) { c.valid_gtin?(s) }],
      'number.check_digits.is_valid_luhn' => ['string', 'bool', ->(s) { c.valid_luhn?(s) }],
      'number.check_digits.my_number_check_digit' => ['string', 'int', ->(s) { c.my_number_check_digit(s) }],
      'number.check_digits.corporate_number_check_digit' => [
        'string', 'int', ->(s) { c.corporate_number_check_digit(s) }
      ],
      'number.check_digits.gtin_check_digit' => ['string', 'int', ->(s) { c.gtin_check_digit(s) }],
      'number.check_digits.luhn_check_digit' => ['string', 'int', ->(s) { c.luhn_check_digit(s) }],
      'number.check_digits.normalize' => ['string', 'string', ->(s) { c.normalize(s) }],
      'number.phone_numbers.format_phone' => ['string', 'string', ->(s) { p.format_phone(s) }],
      'number.phone_numbers.is_valid_phone' => ['string', 'bool', ->(s) { p.valid_phone?(s) }],
      'number.phone_numbers.format_postal_code' => ['string', 'string', ->(s) { p.format_postal_code(s) }],
      'number.public_codes.prefecture_name' => ['string', 'string', ->(s) { k.prefecture_name(s) }],
      'number.public_codes.is_valid_local_government_code' => [
        'string', 'bool', ->(s) { k.valid_local_government_code?(s) }
      ],
      'number.public_codes.local_government_code_check_digit' => [
        'string', 'int', ->(s) { k.local_government_code_check_digit(s) }
      ],
      'number.public_codes.is_valid_school_code' => ['string bool', 'bool', ->(s, l) { k.valid_school_code?(s, l) }],
      'number.public_codes.school_code_check_digit' => ['string', 'int', ->(s) { k.school_code_check_digit(s) }],
      'number.public_codes.is_valid_insurer_number' => ['string', 'bool', ->(s) { k.valid_insurer_number?(s) }],
      'number.public_codes.insurer_number_check_digit' => [
        'string', 'int', ->(s) { k.insurer_number_check_digit(s) }
      ]
    }
  end

  def money_table
    m = HikariKit::Money
    tax = m::Tax
    kn = m::KanjiNumbers
    mode = ->(code) { m::Rounding.of_code(code) }
    # 表の欄の整数: 引数の long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID
    cell = lambda do |v|
      raise Err.new('!INVALID', "税率・金額が整数ではありません: #{v}", HikariKit::Money::ErrorCodes::CELL_NOT_INTEGER) unless INT_RE.match?(v) && v.to_i >= -(1 << 63) && v.to_i < (1 << 63)

      v.to_i
    end
    invoice = lambda do |rows, inclusive, md|
      rmode = mode.call(md) # 列挙の番号が先（docs/boundary-rules.md の 4）
      lines = rows.map do |r| # 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
        raise ProtocolError, '行は 税率|金額 の 2 列です' unless r.length == 2

        tax::Line.new(cell.call(r[0]), cell.call(r[1]))
      end
      tax.invoice(lines, inclusive, rmode).map { |t| [t.rate, t.net, t.tax, t.gross] }
    end
    {
      'money.tax.round' => ['long long enum', 'long', ->(n, dd, md) { tax.round(n, dd, mode.call(md)) }],
      'money.tax.tax_of_net' => ['long int enum', 'long', ->(n, r, md) { tax.tax_of_net(n, r, mode.call(md)) }],
      'money.tax.gross_of_net' => ['long int enum', 'long', ->(n, r, md) { tax.gross_of_net(n, r, mode.call(md)) }],
      'money.tax.tax_in_gross' => ['long int enum', 'long', ->(n, r, md) { tax.tax_in_gross(n, r, mode.call(md)) }],
      'money.tax.net_of_gross' => ['long int enum', 'long', ->(n, r, md) { tax.net_of_gross(n, r, mode.call(md)) }],
      'money.tax.invoice' => ['table bool enum', 'table', invoice],
      'money.kanji_numbers.to_kanji' => ['long', 'string', ->(n) { kn.to_kanji(n) }],
      'money.kanji_numbers.to_daiji' => ['long', 'string', ->(n) { kn.to_daiji(n) }],
      'money.kanji_numbers.receipt_amount' => ['long', 'string', ->(n) { kn.receipt_amount(n) }],
      'money.kanji_numbers.with_commas' => ['long', 'string', ->(n) { kn.with_commas(n) }]
    }
  end

  def nayose_table
    n = HikariKit::Nayose
    parts = lambda do |s|
      p = n.company_parts(s)
      [[p.type, p.position, p.body]]
    end
    {
      'nayose.nayose.normalize_text' => ['string int', 'string', ->(s, f) { n.normalize_text(s, f) }],
      'nayose.nayose.normalize_company' => ['string int enum', 'string', ->(s, f, m) { n.normalize_company(s, f, m) }],
      'nayose.nayose.company_parts' => ['string', 'table', parts],
      'nayose.nayose.normalize_person' => ['string int', 'string', ->(s, f) { n.normalize_person(s, f) }],
      'nayose.nayose.normalize_kana' => ['string int', 'string', ->(s, f) { n.normalize_kana(s, f) }],
      'nayose.nayose.normalize_address' => ['string int', 'string', ->(s, f) { n.normalize_address(s, f) }],
      'nayose.nayose.standard_kanji' => ['string', 'string', ->(s) { n.standard_kanji(s) }]
    }
  end

  def doitsu_table
    d = HikariKit::Doitsu
    {
      'doitsu.score.pair' => ['list:string list:string string', 'string', ->(a, b, s) { d::Score.pair(a, b, s).to_s }],
      'doitsu.cluster.group' => ['table string', 'table', ->(rows, s) { d::Cluster.group(rows, s).map(&:to_list) }],
      'doitsu.cluster.pairs' => ['table string', 'table', ->(rows, s) { d::Cluster.pairs(rows, s).map(&:to_list) }]
    }
  end

  def tsugo_table
    t = HikariKit::Tsugo
    {
      'tsugo.match.reconcile' => [
        'table table string', 'table', ->(l, r, s) { t::Match.reconcile(l, r, s).map(&:to_list) }
      ],
      'tsugo.match.summary' => [
        'table', 'string', ->(rows) { t::Match.summary(rows.map { |r| t::MatchRow.new(r[0], 0, 0) }) }
      ],
      'tsugo.combination.find' => [
        'list:long long string', 'string', ->(a, tg, s) { t::Combination.find(a, tg, s).join('|') }
      ]
    }
  end

  def dates_calc_table
    c = HikariKit::DatesCalc::DateCalc
    {
      'dates.calc.weekday' => ['date enum', 'int', ->(d, s) { c.weekday(d, s) }],
      'dates.calc.weekday_name' => ['date enum', 'string', ->(d, s) { c.weekday_name(d, s) }],
      'dates.calc.is_weekend' => ['date', 'bool', ->(d) { c.weekend?(d) }],
      'dates.calc.next_weekday' => ['date enum bool', 'date', ->(d, w, i) { c.next_weekday(d, w, i) }],
      'dates.calc.prev_weekday' => ['date enum bool', 'date', ->(d, w, i) { c.prev_weekday(d, w, i) }],
      'dates.calc.nth_weekday' => ['int int int enum', 'date', ->(y, m, n, w) { c.nth_weekday(y, m, n, w) }],
      'dates.calc.add_days' => ['date int', 'date', ->(d, n) { c.add_days(d, n) }],
      'dates.calc.add_weeks' => ['date int', 'date', ->(d, n) { c.add_weeks(d, n) }],
      'dates.calc.add_months' => ['date int enum', 'date', ->(d, n, m) { c.add_months(d, n, m) }],
      'dates.calc.add_years' => ['date int enum', 'date', ->(d, n, m) { c.add_years(d, n, m) }],
      'dates.calc.add_ymd' => ['date int int int enum', 'date', ->(d, y, m, dd, e) { c.add_ymd(d, y, m, dd, e) }],
      'dates.calc.diff_days' => ['date date', 'int', ->(a, b) { c.diff_days(a, b) }],
      'dates.calc.diff_weeks' => ['date date', 'int', ->(a, b) { c.diff_weeks(a, b) }],
      'dates.calc.diff_months' => ['date date', 'int', ->(a, b) { c.diff_months(a, b) }],
      'dates.calc.diff_years' => ['date date', 'int', ->(a, b) { c.diff_years(a, b) }],
      'dates.calc.diff_ymd' => ['date date', 'list:int', ->(a, b) { c.diff_ymd(a, b) }],
      'dates.calc.first_of_month' => ['date', 'date', ->(d) { c.first_of_month(d) }],
      'dates.calc.end_of_month' => ['date', 'date', ->(d) { c.end_of_month(d) }],
      'dates.calc.days_in_month' => ['int int', 'int', ->(y, m) { c.days_in_month(y, m) }],
      'dates.calc.is_leap_year' => ['int', 'bool', ->(y) { c.leap_year?(y) }],
      'dates.calc.day_of_year' => ['date', 'int', ->(d) { c.day_of_year(d) }],
      'dates.calc.add_year_month' => ['string int', 'string', ->(ym, n) { c.add_year_month(ym, n) }],
      'dates.calc.diff_year_month' => ['string string', 'int', ->(a, b) { c.diff_year_month(a, b) }],
      'dates.calc.list_year_months' => ['string string', 'list:string', ->(a, b) { c.list_year_months(a, b) }],
      'dates.calc.week_start' => ['date enum', 'date', ->(d, s) { c.week_start(d, s) }],
      'dates.calc.week_end' => ['date enum', 'date', ->(d, s) { c.week_end(d, s) }],
      'dates.calc.iso_week' => ['date', 'int', ->(d) { c.iso_week(d) }],
      'dates.calc.iso_week_year' => ['date', 'int', ->(d) { c.iso_week_year(d) }],
      'dates.calc.week_of_month' => ['date enum', 'int', ->(d, s) { c.week_of_month(d, s) }],
      'dates.calc.fiscal_year' => ['date int', 'int', ->(d, s) { c.fiscal_year(d, s) }],
      'dates.calc.fiscal_year_start' => ['int int', 'date', ->(y, s) { c.fiscal_year_start(y, s) }],
      'dates.calc.fiscal_year_end' => ['int int', 'date', ->(y, s) { c.fiscal_year_end(y, s) }],
      'dates.calc.fiscal_quarter' => ['date int', 'int', ->(d, s) { c.fiscal_quarter(d, s) }],
      'dates.calc.quarter_start' => ['date int', 'date', ->(d, s) { c.quarter_start(d, s) }],
      'dates.calc.quarter_end' => ['date int', 'date', ->(d, s) { c.quarter_end(d, s) }],
      'dates.calc.fiscal_half' => ['date int', 'int', ->(d, s) { c.fiscal_half(d, s) }],
      'dates.calc.overlaps' => ['date date date date', 'bool', ->(a, b, x, y) { c.overlaps?(a, b, x, y) }],
      'dates.calc.overlap_days' => ['date date date date', 'int', ->(a, b, x, y) { c.overlap_days(a, b, x, y) }],
      'dates.calc.list_days' => ['date date int', 'list:date', ->(a, b, w) { c.list_days(a, b, w) }],
      'dates.calc.is_valid_date' => ['string', 'bool', ->(t) { c.valid_date?(t) }],
      'dates.wareki.era_of' => ['date', 'string', ->(d) { c.era_of(d) }],
      'dates.wareki.era_year' => ['date', 'int', ->(d) { c.era_year(d) }],
      'dates.wareki.eras' => ['', 'table', -> { c.eras }],
      'dates.wareki.to_seireki' => ['string int', 'int', ->(e, y) { c.to_seireki(e, y) }],
      'dates.wareki.year_from_code' => ['string enum', 'int', ->(t, r) { c.year_from_code(t, r) }],
      'dates.wareki.from_code' => ['string enum', 'date', ->(t, r) { c.from_code(t, r) }],
      'dates.wareki.to_code' => ['date enum', 'string', ->(d, r) { c.to_code(d, r) }],
      'dates.wareki.code_to_ymd' => ['string enum', 'string', ->(t, r) { c.code_to_ymd(t, r) }],
      'dates.wareki.ymd_to_code' => ['string enum', 'string', ->(t, r) { c.ymd_to_code(t, r) }],
      'dates.wareki.format_with_rule' => ['date enum enum', 'string', ->(d, s, r) { c.format_with_rule(d, s, r) }],
      'dates.calc.eto_of_year' => ['int', 'string', ->(y) { c.eto_of_year(y) }],
      'dates.calc.eto_of_day' => ['date', 'string', ->(d) { c.eto_of_day(d) }],
      'dates.ages.school_grade' => ['date date', 'int', ->(b, o) { c.school_grade(b, o) }]
    }
  end

  def dates_text_table
    t = HikariKit::DatesText::DateText
    {
      'dates.text.parse_date' => ['string', 'date', ->(x) { t.parse_date(x) }],
      'dates.text.format_date' => ['date string', 'string', ->(d, p) { t.format_date(d, p) }],
      'dates.text.format_range' => ['date date enum', 'string', ->(a, b, s) { t.format_range(a, b, s) }],
      'dates.text.parse_year_month' => ['string', 'string', ->(x) { t.parse_year_month(x) }],
      'dates.text.format_year_month' => ['string enum', 'string', ->(ym, s) { t.format_year_month(ym, s) }]
    }
  end

  def dates_calendar_table
    k = HikariKit::DatesCalendar::Calendar
    h = HikariKit::DatesCalendar::HolidayList
    {
      'dates.calendar.normalize' => ['string', 'string', ->(c) { k.normalize(c) }],
      'dates.calendar.is_business_day' => ['date string', 'bool', ->(d, c) { k.business_day?(d, c) }],
      'dates.calendar.closed_reason' => ['date string', 'string', ->(d, c) { k.closed_reason(d, c) }],
      'dates.calendar.next_business_day' => ['date string', 'date', ->(d, c) { k.next_business_day(d, c) }],
      'dates.calendar.prev_business_day' => ['date string', 'date', ->(d, c) { k.prev_business_day(d, c) }],
      'dates.calendar.add_business_days' => ['date int string', 'date', ->(d, n, c) { k.add_business_days(d, n, c) }],
      'dates.calendar.adjust' => ['date enum string', 'date', ->(d, m, c) { k.adjust(d, m, c) }],
      'dates.calendar.count_business_days' => ['date date string', 'int', ->(a, b, c) { k.count_business_days(a, b, c) }],
      'dates.calendar.list_business_days' => [
        'date date string', 'list:date', ->(a, b, c) { k.list_business_days(a, b, c) }
      ],
      'dates.calendar.list_closed_days' => ['date date string', 'table', ->(a, b, c) { k.list_closed_days(a, b, c) }],
      'dates.calendar.business_days_in_month' => [
        'int int string', 'int', ->(y, m, c) { k.business_days_in_month(y, m, c) }
      ],
      'dates.calendar.nth_business_day' => [
        'int int int string', 'date', ->(y, m, n, c) { k.nth_business_day(y, m, n, c) }
      ],
      'dates.calendar.last_business_day' => ['int int string', 'date', ->(y, m, c) { k.last_business_day(y, m, c) }],
      'dates.calendar.add_business_minutes' => [
        'string int string string', 'string', ->(t, n, hr, c) { k.add_business_minutes(t, n, hr, c) }
      ],
      'dates.calendar.business_minutes_between' => [
        'string string string string', 'int', ->(a, b, hr, c) { k.business_minutes_between(a, b, hr, c) }
      ],
      'dates.holidays.list_year' => ['int', 'table', ->(y) { h.list_year(y) }],
      'dates.holidays.list_range' => ['date date', 'table', ->(a, b) { h.list_range(a, b) }],
      'dates.holidays.next_holiday' => ['date', 'table', ->(d) { [h.next_holiday(d)] }]
    }
  end

  # モジュール id, lib/hikarikit/ のファイル名, 表を作るメソッド
  MODULE_LOADERS = [
    ['dates', 'dates', :dates_table], ['text', 'text', :text_table], ['number', 'number', :number_table],
    ['money', 'money', :money_table],
    ['nayose', 'nayose', :nayose_table],
    ['doitsu', 'doitsu', :doitsu_table], ['tsugo', 'tsugo', :tsugo_table],
    ['dates_calc', 'dates_calc', :dates_calc_table], ['dates_text', 'dates_text', :dates_text_table],
    ['dates_calendar', 'dates_calendar', :dates_calendar_table]
  ].freeze

  # 拡充の新しいモジュール（docs/porting-guide-4.md）。表は runner/tables_a.rb（グループ A）・ほかのファイル（グループ B）にある。
  # 10 は上の既存のモジュールの数。これより後ろの関数は long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）。
  # 既存のモジュールの数（MODULE_LOADERS の先頭 10 個）。これより後ろ（と expansion_loaders）が拡充のモジュール。
  LEGACY_MODULES = 10
  LONG_MIN_INVALID = Set.new

  # 拡充の新しいモジュールの読み込みの表（runner/tables_*.rb が EXPANSION_LOADERS_<グループ> を定義する）
  def expansion_loaders
    HikariKitRunner.constants.grep(/\AEXPANSION_LOADERS_/).sort.flat_map { |c| HikariKitRunner.const_get(c) }
  end

  # 呼べる関数の表と、読み込めなかったモジュールの一覧を返す
  def load_functions
    funcs = {}
    missing = []
    (MODULE_LOADERS + expansion_loaders).each_with_index do |(name, file, builder), index|
      unless File.exist?(File.join(LIB_DIR, 'hikarikit', "#{file}.rb"))
        missing << name
        next
      end
      begin
        require "hikarikit/#{file}"
      rescue LoadError
        missing << name
        next
      end
      is_expansion = index >= LEGACY_MODULES
      send(builder).each do |fid, (types, ret, fn)|
        funcs[fid] = [types.split, ret, fn]
        LONG_MIN_INVALID << fid if is_expansion
      end
    end
    [funcs, missing]
  end

  # ---------------------------------------------------------------------------
  # エラーの表記
  # ---------------------------------------------------------------------------

  def error_code(e)
    return e.code if e.is_a?(Err)
    if e.respond_to?(:kind) && e.kind.is_a?(Symbol) # 日付: !RANGE !INVALID !PARSE（会社のカレンダーの定義の誤りは !INVALID@場所）
      where = e.respond_to?(:where) ? e.where : nil
      return "!#{e.kind.to_s.upcase}#{where.nil? ? '' : "@#{where}"}"
    end
    return "!INVALID@#{e.record}:#{e.field}" if e.respond_to?(:record) && e.respond_to?(:field) # 全銀ファイル
    return "!INVALID@#{e.index}" if e.respond_to?(:index) && e.index.is_a?(Integer) # 文字

    '!INVALID'
  end

  def one_line(s)
    s.to_s.tr("\t\r\n", '   ')
  end

  # ---------------------------------------------------------------------------
  # 1 行の処理
  # ---------------------------------------------------------------------------

  # 1 行を処理して、返す 1 行（改行なし）を返す。nil は終了。
  def handle(line, funcs)
    return nil if line == '!quit'
    return "OK\thikarikit-runner\truby\t#{VERSION}\t#{funcs.length}" if line == '!hello'
    return "OK\t#{funcs.keys.sort.join('|')}" if line == '!list'

    fields = line.split("\t", -1)
    fid = fields[0]
    return "ERR\t!PROTOCOL\t#{one_line("この実行役にない関数です: #{fid}")}" unless funcs.key?(fid)

    types, ret, fn = funcs[fid]
    raw = fields[1..]
    required = 0
    types.each_with_index { |t, i| required = i + 1 unless t.end_with?('?') }
    if raw.length < required || raw.length > types.length
      return "ERR\t!PROTOCOL\t#{one_line("引数の数が違います（#{required}〜#{types.length} 個。受け取ったのは #{raw.length} 個）")}"
    end

    begin
      args = []
      types.each_with_index do |t, i|
        optional = t.end_with?('?')
        t = t.chomp('?')
        if i >= raw.length || raw[i] == NULL
          raise ProtocolError, "#{i + 1} 番目の引数は省略できません" unless optional

          args << nil
        else
          args << parse_value(t, raw[i])
        end
      end
    rescue ProtocolError => e
      return "ERR\t!PROTOCOL\t#{one_line(e.message)}"
    rescue Err => e # 形は合うが存在しない日付（!INVALID）
      return "ERR\t#{one_line(e.code)}\t#{one_line(e.message)}"
    end
    if LONG_MIN_INVALID.include?(fid) && types.each_with_index.any? { |t, i| t.chomp('?') == 'long' && args[i] == -(1 << 63) }
      return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません"
    end
    begin
      "OK\t#{format_value(ret, fn.call(*args))}"
    rescue ProtocolError => e
      "ERR\t!PROTOCOL\t#{one_line(e.message)}"
    rescue ArgumentError, Err => e
      "ERR\t#{one_line(error_code(e))}\t#{one_line(e.message)}"
    rescue StandardError, NotImplementedError, SystemStackError => e # 1 行の失敗で止まらない
      "ERR\t!INTERNAL\t#{one_line("#{e.class}: #{e.message}")}"
    end
  end

  def main
    funcs, = load_functions
    input = $stdin
    input.binmode
    out = $stdout
    out.binmode
    input.each_line do |raw|
      line = raw.chomp("\n").force_encoding(Encoding::UTF_8).scrub
      res = handle(line, funcs)
      break if res.nil?

      out.write("#{res.encode(Encoding::UTF_8)}\n".b)
      out.flush
    end
  end
end

HikariKitRunner.main if $PROGRAM_NAME == __FILE__
