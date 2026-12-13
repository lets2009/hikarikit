# frozen_string_literal: true

# JP Hikari Kit Ruby 版の実行役: 拡充の新しいモジュール（グループ A）の関数の表。
# 関数 id => [引数の型の並び, 戻り値の型, 呼び出し]。取り決めは docs/runner-protocol.md・docs/porting-guide-4.md。
# runner.rb から読み込まれ、EXPANSION_LOADERS_A（モジュール id, lib/hikarikit/ のファイル名, 表を作るメソッド）で登録する。
# 手本は python/runner/runner.py の _<モジュール>()。

module HikariKitRunner
  module_function

  def time_table
    ns = HikariKit::TimeCalc
    {
      'time.clock.parse' => ['string', 'string', ->(t) { ns::Clock.parse(t) }],
      'time.clock.format' => ['string enum', 'string', ->(t, s) { ns::Clock.format(t, s) }],
      'time.clock.to_minutes' => ['string', 'int', ->(t) { ns::Clock.to_minutes(t) }],
      'time.clock.from_minutes' => ['long', 'string', ->(m) { ns::Clock.from_minutes(m) }],
      'time.clock.diff_minutes' => ['string string bool', 'int', ->(a, b, o) { ns::Clock.diff_minutes(a, b, o) }],
      'time.clock.add_minutes' => ['string long', 'string', ->(t, m) { ns::Clock.add_minutes(t, m) }],
      'time.clock.overlap_minutes' => [
        'string string string string', 'int',
        ->(a, b, c, d) { ns::Clock.overlap_minutes(a, b, c, d) }
      ],
      'time.duration.parse' => ['string', 'int', ->(t) { ns::Duration.parse(t) }],
      'time.duration.format' => ['long enum', 'string', ->(m, s) { ns::Duration.format(m, s) }],
      'time.duration.to_decimal' => ['long int enum', 'string', ->(m, d, r) { ns::Duration.to_decimal(m, d, r) }],
      'time.duration.from_decimal' => ['string enum', 'int', ->(t, r) { ns::Duration.from_decimal(t, r) }],
      'time.duration.hms_to_seconds' => ['string', 'int', ->(t) { ns::Duration.hms_to_seconds(t) }],
      'time.duration.seconds_to_hms' => ['long', 'string', ->(s) { ns::Duration.seconds_to_hms(s) }],
      'time.duration.round_minutes' => ['long int enum', 'long', ->(m, u, r) { ns::Duration.round_minutes(m, u, r) }],
      'time.datetime.add_minutes' => ['string long', 'string', ->(t, m) { ns::DateTime.add_minutes(t, m) }],
      'time.datetime.diff_minutes' => ['string string', 'long', ->(a, b) { ns::DateTime.diff_minutes(a, b) }]
    }
  end

  def dates_terms_table
    ns = HikariKit::DatesTerms
    {
      'dates.terms.parse' => ['string', 'string', ->(t) { ns::Terms.parse(t) }],
      'dates.terms.format' => ['string', 'string', ->(t) { ns::Terms.format(t) }],
      'dates.terms.closing_date' => ['date long', 'date', ->(d, c) { ns::Terms.closing_date(d, c) }],
      'dates.terms.closing_period' => ['date long', 'list:date', ->(d, c) { ns::Terms.closing_period(d, c) }],
      'dates.terms.closing_dates' => [
        'string string int', 'list:date',
        ->(a, b, c) { ns::Terms.closing_dates(a, b, c) }
      ],
      'dates.terms.fiscal_month' => ['date int enum', 'string', ->(d, c, n) { ns::Terms.fiscal_month(d, c, n) }],
      'dates.terms.fiscal_month_range' => [
        'string int enum', 'list:date',
        ->(ym, c, n) { ns::Terms.fiscal_month_range(ym, c, n) }
      ],
      'dates.terms.payment_date' => [
        'date string string enum', 'date',
        ->(d, t, c, a) { ns::Terms.payment_date(d, t, c, a) }
      ],
      'dates.terms.payment_dates' => [
        'string string string string enum', 'list:date',
        ->(a, b, t, c, j) { ns::Terms.payment_dates(a, b, t, c, j) }
      ],
      'dates.terms.bill_due_date' => [
        'date string string enum', 'date',
        ->(d, s, c, a) { ns::Terms.bill_due_date(d, s, c, a) }
      ],
      'dates.terms.contract_end' => ['date string enum', 'date', ->(d, t, f) { ns::Contract.contract_end(d, t, f) }],
      'dates.terms.warranty_end' => ['date string', 'date', ->(d, t) { ns::Contract.warranty_end(d, t) }],
      'dates.terms.renewal_end' => [
        'date string int enum', 'date',
        ->(d, t, n, f) { ns::Contract.renewal_end(d, t, n, f) }
      ],
      'dates.terms.current_term' => [
        'date string date enum', 'list:date',
        ->(d, t, o, f) { ns::Contract.current_term(d, t, o, f) }
      ],
      'dates.terms.notice_deadline' => [
        'date string enum string enum', 'date',
        ->(d, n, e, c, a) { ns::Contract.notice_deadline(d, n, e, c, a) }
      ],
      'dates.terms.prorate' => [
        'long date date enum enum', 'long',
        ->(m, a, b, bs, r) { ns::Prorate.prorate(m, a, b, bs, r) }
      ],
      'dates.terms.prorate_business' => [
        'long date date string enum', 'long',
        ->(m, a, b, c, r) { ns::Prorate.prorate_business(m, a, b, c, r) }
      ],
      'dates.terms.recur_next' => [
        'string date date int string', 'list:date',
        ->(r, a, f, n, c) { ns::Recur.recur_next(r, a, f, n, c) }
      ]
    }
  end

  def encoding_table
    ns = HikariKit::CharEncoding
    {
      'encoding.convert.apply_replace_table' => [
        'string string', 'string',
        ->(a, b) { ns::Convert.apply_replace_table(a, b) }
      ],
      'encoding.utf8.encode' => ['string', 'bytes', ->(a) { ns::Utf8.encode(a) }],
      'encoding.utf8.decode' => ['bytes', 'string', ->(a) { ns::Utf8.decode(a) }],
      'encoding.utf8.is_valid' => ['bytes', 'bool', ->(a) { ns::Utf8.is_valid(a) }],
      'encoding.utf16.encode' => ['string enum bool', 'bytes', ->(a, b, c) { ns::Utf16.encode(a, b, c) }],
      'encoding.utf16.decode' => ['bytes enum', 'string', ->(a, b) { ns::Utf16.decode(a, b) }],
      'encoding.bom.detect' => ['bytes', 'string', ->(a) { ns::Bom.detect(a) }],
      'encoding.bom.strip' => ['bytes', 'bytes', ->(a) { ns::Bom.strip(a) }],
      'encoding.cp932.encode' => ['string enum string', 'bytes', ->(a, b, c) { ns::Cp932.encode(a, b, c) }],
      'encoding.cp932.find_unconvertible' => [
        'string string', 'long',
        ->(a, b) { ns::Cp932.find_unconvertible(a, b) }
      ],
      'encoding.cp932.decode' => ['bytes enum', 'string', ->(a, b) { ns::Cp932.decode(a, b) }],
      'encoding.ebcdic.encode' => ['string enum enum', 'bytes', ->(a, b, c) { ns::Ebcdic.encode(a, b, c) }],
      'encoding.ebcdic.decode' => ['bytes enum enum', 'string', ->(a, b, c) { ns::Ebcdic.decode(a, b, c) }],
      'encoding.ebcdic.find_unconvertible' => [
        'string enum', 'long',
        ->(a, b) { ns::Ebcdic.find_unconvertible(a, b) }
      ],
      'encoding.ebcdic.is_valid' => ['bytes enum', 'bool', ->(a, b) { ns::Ebcdic.is_valid(a, b) }],
      'encoding.custom.check_table' => ['string', 'long', ->(a) { ns::Custom.check_table(a) }],
      'encoding.custom.encode' => ['string string enum', 'bytes', ->(a, b, c) { ns::Custom.encode(a, b, c) }],
      'encoding.custom.decode' => ['bytes string enum', 'string', ->(a, b, c) { ns::Custom.decode(a, b, c) }]
    }
  end

  def text_check_table
    ns = HikariKit::TextCheck
    {
      'text_check.kind.is_zenkaku_kana' => ['string int', 'bool', ->(a, b) { ns::Kind.is_zenkaku_kana(a, b) }],
      'text_check.kind.is_hankaku_kana' => ['string int', 'bool', ->(a, b) { ns::Kind.is_hankaku_kana(a, b) }],
      'text_check.kind.is_hiragana' => ['string int', 'bool', ->(a, b) { ns::Kind.is_hiragana(a, b) }],
      'text_check.kind.is_alnum' => ['string enum', 'bool', ->(a, b) { ns::Kind.is_alnum(a, b) }],
      'text_check.kind.is_digits' => ['string enum', 'bool', ->(a, b) { ns::Kind.is_digits(a, b) }],
      'text_check.kind.find_platform_dependent' => ['string', 'long', ->(a) { ns::Kind.find_platform_dependent(a) }],
      'text_check.kind.jis_level' => ['string', 'int', ->(a) { ns::Kind.jis_level(a) }],
      'text_check.kind.is_jis_x0208' => ['string int bool', 'bool', ->(a, b, c) { ns::Kind.is_jis_x0208(a, b, c) }],
      'text_check.kind.find_nonbmp' => ['string', 'long', ->(a) { ns::Kind.find_nonbmp(a) }],
      'text_check.kind.count_nonbmp' => ['string', 'long', ->(a) { ns::Kind.count_nonbmp(a) }],
      'text_check.kind.find_control' => ['string int', 'long', ->(a, b) { ns::Kind.find_control(a, b) }],
      'text_check.kind.is_postal_code' => ['string enum', 'bool', ->(a, b) { ns::Kind.is_postal_code(a, b) }],
      'text_check.kind.format_postal_code' => [
        'string bool', 'string',
        ->(a, b) { ns::Kind.format_postal_code(a, b) }
      ],
      'text_check.kind.is_email' => ['string bool', 'bool', ->(a, b) { ns::Kind.is_email(a, b) }],
      'text_check.kind.is_kana_name' => ['string enum enum', 'bool', ->(a, b, c) { ns::Kind.is_kana_name(a, b, c) }],
      'text_check.clean.trim' => ['string enum enum', 'string', ->(a, b, c) { ns::Clean.trim(a, b, c) }],
      'text_check.clean.squeeze_spaces' => [
        'string enum enum', 'string',
        ->(a, b, c) { ns::Clean.squeeze_spaces(a, b, c) }
      ],
      'text_check.clean.normalize_newline' => [
        'string enum', 'string',
        ->(a, b) { ns::Clean.normalize_newline(a, b) }
      ],
      'text_check.clean.has_bom' => ['string', 'bool', ->(a) { ns::Clean.has_bom(a) }],
      'text_check.clean.strip_bom' => ['string', 'string', ->(a) { ns::Clean.strip_bom(a) }],
      'text_check.clean.add_bom' => ['string', 'string', ->(a) { ns::Clean.add_bom(a) }],
      'text_check.clean.remove_control' => ['string int', 'string', ->(a, b) { ns::Clean.remove_control(a, b) }]
    }
  end

  def fixed_table
    ns = HikariKit::Fixed
    {
      'fixed.width.byte_length' => ['string enum', 'long', ->(a, b) { ns::Width.byte_length(a, b) }],
      'fixed.width.fits' => ['string long enum', 'bool', ->(a, b, c) { ns::Width.fits(a, b, c) }],
      'fixed.width.truncate' => ['string long enum', 'string', ->(a, b, c) { ns::Width.truncate(a, b, c) }],
      'fixed.pad.ljust' => [
        'string long string enum enum', 'string',
        ->(a, b, c, d, e) { ns::Pad.ljust(a, b, c, d, e) }
      ],
      'fixed.pad.rjust' => [
        'string long string enum enum', 'string',
        ->(a, b, c, d, e) { ns::Pad.rjust(a, b, c, d, e) }
      ],
      'fixed.pad.zero_pad' => ['long long enum', 'string', ->(a, b, c) { ns::Pad.zero_pad(a, b, c) }],
      'fixed.record.record_length' => ['string', 'long', ->(a) { ns::Record.record_length(a) }],
      'fixed.record.split' => ['string string', 'table', ->(a, b) { ns::Record.split(a, b) }],
      'fixed.record.split_hex' => ['bytes string', 'table', ->(a, b) { ns::Record.split_hex(a, b) }],
      'fixed.record.join_hex' => ['string table', 'bytes', ->(a, b) { ns::Record.join_hex(a, b) }],
      'fixed.record.join' => ['string table', 'string', ->(a, b) { ns::Record.join(a, b) }]
    }
  end

  def csv_table
    ns = HikariKit::Csv
    {
      'csv.line.quote_field' => ['string enum enum', 'string', ->(a, b, c) { ns::Line.quote_field(a, b, c) }],
      'csv.line.neutralize_formula' => ['string bool', 'string', ->(a, b) { ns::Line.neutralize_formula(a, b) }],
      'csv.line.parse_record' => ['string enum', 'table', ->(a, b) { ns::Line.parse_record(a, b) }],
      'csv.line.format_record' => ['table enum enum', 'string', ->(a, b, c) { ns::Line.format_record(a, b, c) }],
      'csv.sheet.parse' => ['string enum bool', 'table', ->(a, b, c) { ns::Sheet.parse(a, b, c) }],
      'csv.sheet.format' => [
        'table enum enum enum int', 'string',
        ->(a, b, c, d, e) { ns::Sheet.format(a, b, c, d, e) }
      ],
      'csv.sheet.detect_delimiter' => ['string', 'int', ->(a) { ns::Sheet.detect_delimiter(a) }],
      'csv.sheet.record_count' => ['string enum', 'long', ->(a, b) { ns::Sheet.record_count(a, b) }],
      'csv.sheet.column_counts' => ['string enum', 'list:int', ->(a, b) { ns::Sheet.column_counts(a, b) }],
      'csv.sheet.check_columns' => ['string enum long', 'long', ->(a, b, c) { ns::Sheet.check_columns(a, b, c) }],
      'csv.sheet.get_cell' => ['string enum long long', 'string', ->(a, b, c, d) { ns::Sheet.get_cell(a, b, c, d) }],
      'csv.cell.column_to_number' => ['string', 'int', ->(a) { ns::Cell.column_to_number(a) }],
      'csv.cell.number_to_column' => ['long', 'string', ->(a) { ns::Cell.number_to_column(a) }],
      'csv.cell.parse_ref' => ['string', 'list:int', ->(a) { ns::Cell.parse_ref(a) }],
      'csv.cell.format_ref' => ['long long enum', 'string', ->(a, b, c) { ns::Cell.format_ref(a, b, c) }],
      'csv.cell.parse_range' => ['string', 'list:int', ->(a) { ns::Cell.parse_range(a) }]
    }
  end

  def numtext_table
    ns = HikariKit::Numtext
    {
      'numtext.parse.amount' => ['string enum', 'long', ->(t, m) { ns::Parse.amount(t, m) }],
      'numtext.parse.fixed' => ['string int enum', 'long', ->(t, s, m) { ns::Parse.fixed(t, s, m) }],
      'numtext.kanji.parse' => ['string', 'long', ->(t) { ns::Kanji.parse(t) }],
      'numtext.kanji.to_positional' => ['long', 'string', ->(n) { ns::Kanji.to_positional(n) }],
      'numtext.format.fixed' => ['long int bool', 'string', ->(v, s, c) { ns::Format.fixed(v, s, c) }],
      'numtext.format.negative' => ['long enum', 'string', ->(a, s) { ns::Format.negative(a, s) }],
      'numtext.format.man_oku' => ['long enum', 'string', ->(a, s) { ns::Format.man_oku(a, s) }],
      'numtext.format.to_unit' => ['long enum int enum', 'long', ->(a, u, s, m) { ns::Format.to_unit(a, u, s, m) }],
      'numtext.format.from_unit' => [
        'long int enum enum', 'long',
        ->(v, s, u, m) { ns::Format.from_unit(v, s, u, m) }
      ],
      'numtext.fixed.rescale' => ['long int int enum', 'long', ->(v, f, t, m) { ns::Fixed.rescale(v, f, t, m) }]
    }
  end

  def allocate_table
    ns = HikariKit::Allocate
    {
      'allocate.split.by_ratio' => ['long list:long enum', 'list:long', ->(t, w, r) { ns::Split.by_ratio(t, w, r) }],
      'allocate.split.equal' => ['long int enum', 'list:long', ->(t, n, r) { ns::Split.equal(t, n, r) }],
      'allocate.split.discount' => ['list:long long enum', 'list:long', ->(a, d, r) { ns::Split.discount(a, d, r) }],
      'allocate.split.tax_to_lines' => [
        'list:long int enum enum', 'table',
        ->(n, rate, m, r) { ns::Split.tax_to_lines(n, rate, m, r) }
      ],
      'allocate.price.line_total' => ['string string enum', 'long', ->(p, q, m) { ns::Price.line_total(p, q, m) }],
      'allocate.price.apply_rate' => ['long string enum', 'long', ->(a, r, m) { ns::Price.apply_rate(a, r, m) }],
      'allocate.price.discount' => [
        'long enum string enum', 'long',
        ->(a, k, v, m) { ns::Price.discount(a, k, v, m) }
      ],
      'allocate.price.margin_to_markup' => [
        'string int enum', 'string',
        ->(x, s, m) { ns::Price.margin_to_markup(x, s, m) }
      ],
      'allocate.price.markup_to_margin' => [
        'string int enum', 'string',
        ->(x, s, m) { ns::Price.markup_to_margin(x, s, m) }
      ],
      'allocate.price.price_from_cost' => [
        'long enum string enum', 'long',
        ->(c, k, p, m) { ns::Price.price_from_cost(c, k, p, m) }
      ],
      'allocate.average.weighted' => [
        'list:string list:string int enum', 'string',
        ->(p, q, s, m) { ns::Average.weighted(p, q, s, m) }
      ],
      'allocate.average.moving' => ['table int enum', 'table', ->(r, s, m) { ns::Average.moving(r, s, m) }],
      'allocate.average.total' => [
        'table string int enum', 'list:string',
        ->(r, i, s, m) { ns::Average.total(r, i, s, m) }
      ]
    }
  end

  def decimal_format_table
    ns = HikariKit::DecimalFormat
    {
      'decimal_format.packed.encode' => [
        'long int bool enum enum', 'bytes',
        ->(v, d, s, p, o) { ns::Packed.encode(v, d, s, p, o) }
      ],
      'decimal_format.packed.decode' => ['bytes enum bool', 'long', ->(b, st, s) { ns::Packed.decode(b, st, s) }],
      'decimal_format.packed.is_valid' => ['bytes enum bool', 'bool', ->(b, st, s) { ns::Packed.is_valid(b, st, s) }],
      'decimal_format.zoned.encode' => [
        'long int bool enum enum enum', 'bytes',
        ->(v, d, s, st, p, o) { ns::Zoned.encode(v, d, s, st, p, o) }
      ],
      'decimal_format.zoned.decode' => ['bytes enum bool', 'long', ->(b, st, s) { ns::Zoned.decode(b, st, s) }],
      'decimal_format.zoned.is_valid' => ['bytes enum bool', 'bool', ->(b, st, s) { ns::Zoned.is_valid(b, st, s) }],
      'decimal_format.binary.size' => ['int enum', 'int', ->(d, t) { ns::Binary.size(d, t) }],
      'decimal_format.binary.encode' => [
        'long int bool enum enum enum', 'bytes',
        ->(v, d, s, e, t, o) { ns::Binary.encode(v, d, s, e, t, o) }
      ],
      'decimal_format.binary.decode' => [
        'bytes int bool enum enum bool', 'long',
        ->(b, d, s, e, t, c) { ns::Binary.decode(b, d, s, e, t, c) }
      ]
    }
  end

  def migrate_table
    ns = HikariKit::Migrate
    {
      'migrate.convert.apply' => ['table table string', 'table', ->(a, b, c) { ns::MigrateConvert.apply(a, b, c) }],
      'migrate.convert.apply_column' => [
        'table int string list:string string', 'table',
        ->(a, b, c, d, e) { ns::MigrateConvert.apply_column(a, b, c, d, e) }
      ],
      'migrate.convert.check_defs' => ['table int', 'int', ->(a, b) { ns::MigrateConvert.check_defs(a, b) }],
      'migrate.convert.errors' => ['table table string', 'table', ->(a, b, c) { ns::MigrateConvert.errors(a, b, c) }],
      'migrate.convert.find_overflow' => [
        'table table string', 'table',
        ->(a, b, c) { ns::MigrateConvert.find_overflow(a, b, c) }
      ],
      'migrate.convert.kinds' => ['', 'list:string', -> { ns::MigrateConvert.kinds() }],
      'migrate.convert.value' => [
        'string string list:string', 'string',
        ->(a, b, c) { ns::MigrateConvert.value(a, b, c) }
      ],
      'migrate.value.fit_decimal' => [
        'string int int enum', 'string',
        ->(a, b, c, d) { ns::MigrateValue.fit_decimal(a, b, c, d) }
      ],
      'migrate.value.fit_int' => ['string int bool', 'string', ->(a, b, c) { ns::MigrateValue.fit_int(a, b, c) }],
      'migrate.value.fit_text' => [
        'string int enum enum', 'string',
        ->(a, b, c, d) { ns::MigrateValue.fit_text(a, b, c, d) }
      ],
      'migrate.value.is_blank' => ['string', 'bool', ->(a) { ns::MigrateValue.is_blank(a) }],
      'migrate.value.length' => ['string enum', 'int', ->(a, b) { ns::MigrateValue.length(a, b) }],
      'migrate.value.pad' => ['string int string enum', 'string', ->(a, b, c, d) { ns::MigrateValue.pad(a, b, c, d) }],
      'migrate.value.parse_bool' => ['string', 'bool', ->(a) { ns::MigrateValue.parse_bool(a) }],
      'migrate.value.parse_number' => ['string enum', 'string', ->(a, b) { ns::MigrateValue.parse_number(a, b) }],
      'migrate.value.set_scale' => ['string int enum', 'string', ->(a, b, c) { ns::MigrateValue.set_scale(a, b, c) }],
      'migrate.value.split_part' => [
        'string string int', 'string',
        ->(a, b, c) { ns::MigrateValue.split_part(a, b, c) }
      ],
      'migrate.value.substr' => ['string int int', 'string', ->(a, b, c) { ns::MigrateValue.substr(a, b, c) }]
    }
  end

  def codemap_table
    ns = HikariKit::Codemap
    {
      'codemap.map.apply' => ['string table string', 'string', ->(a, b, c) { ns::CodeMap.apply(a, b, c) }],
      'codemap.map.apply_all' => [
        'list:string table string', 'list:string',
        ->(a, b, c) { ns::CodeMap.apply_all(a, b, c) }
      ],
      'codemap.map.apply_column' => [
        'table int table string', 'table',
        ->(a, b, c, d) { ns::CodeMap.apply_column(a, b, c, d) }
      ],
      'codemap.map.check' => ['table string', 'table', ->(a, b) { ns::CodeMap.check(a, b) }],
      'codemap.map.compose' => ['table table string', 'table', ->(a, b, c) { ns::CodeMap.compose(a, b, c) }],
      'codemap.map.find_cycles' => ['table string', 'table', ->(a, b) { ns::CodeMap.find_cycles(a, b) }],
      'codemap.map.invert' => ['table string', 'table', ->(a, b) { ns::CodeMap.invert(a, b) }],
      'codemap.map.many_to_one' => ['table string', 'table', ->(a, b) { ns::CodeMap.many_to_one(a, b) }],
      'codemap.map.normalize_key' => ['string int', 'string', ->(a, b) { ns::CodeMap.normalize_key(a, b) }],
      'codemap.map.one_to_many' => ['table string', 'table', ->(a, b) { ns::CodeMap.one_to_many(a, b) }],
      'codemap.map.unmapped' => [
        'list:string table string', 'list:string',
        ->(a, b, c) { ns::CodeMap.unmapped(a, b, c) }
      ],
      'codemap.map.unused' => ['list:string table string', 'list:string', ->(a, b, c) { ns::CodeMap.unused(a, b, c) }]
    }
  end

  def reconcile_totals_table
    ns = HikariKit::ReconcileTotals
    {
      'reconcile_totals.total.block_hashes' => [
        'table int string', 'table',
        ->(a, b, c) { ns::Totals.block_hashes(a, b, c) }
      ],
      'reconcile_totals.total.column_hash' => [
        'table int string', 'string',
        ->(a, b, c) { ns::Totals.column_hash(a, b, c) }
      ],
      'reconcile_totals.total.column_hash_ordered' => [
        'table int string', 'string',
        ->(a, b, c) { ns::Totals.column_hash_ordered(a, b, c) }
      ],
      'reconcile_totals.total.column_sum' => [
        'table int string', 'string',
        ->(a, b, c) { ns::Totals.column_sum(a, b, c) }
      ],
      'reconcile_totals.total.compare_totals' => [
        'table table', 'table',
        ->(a, b) { ns::Totals.compare_totals(a, b) }
      ],
      'reconcile_totals.total.control_totals' => [
        'table string string', 'table',
        ->(a, b, c) { ns::Totals.control_totals(a, b, c) }
      ],
      'reconcile_totals.total.group_totals' => [
        'table int int string', 'table',
        ->(a, b, c, d) { ns::Totals.group_totals(a, b, c, d) }
      ],
      'reconcile_totals.total.row_hash' => ['list:string string', 'string', ->(a, b) { ns::Totals.row_hash(a, b) }],
      'reconcile_totals.total.sha256_hex' => ['string', 'string', ->(a) { ns::Totals.sha256_hex(a) }],
      'reconcile_totals.total.table_hash' => ['table string', 'string', ->(a, b) { ns::Totals.table_hash(a, b) }],
      'reconcile_totals.total.table_hash_ordered' => [
        'table string', 'string',
        ->(a, b) { ns::Totals.table_hash_ordered(a, b) }
      ],
      'reconcile_totals.total.unmatched_rows' => [
        'table table string', 'table',
        ->(a, b, c) { ns::Totals.unmatched_rows(a, b, c) }
      ]
    }
  end

  def delta_table
    ns = HikariKit::Delta
    {
      'delta.diff.added' => ['table table string', 'table', ->(a, b, c) { ns::Diff.added(a, b, c) }],
      'delta.diff.changed_columns' => [
        'table table string', 'table',
        ->(a, b, c) { ns::Diff.changed_columns(a, b, c) }
      ],
      'delta.diff.changed_rows' => ['table table string', 'table', ->(a, b, c) { ns::Diff.changed_rows(a, b, c) }],
      'delta.diff.deleted' => ['table table string', 'table', ->(a, b, c) { ns::Diff.deleted(a, b, c) }],
      'delta.diff.diff' => ['table table string', 'table', ->(a, b, c) { ns::Diff.diff(a, b, c) }],
      'delta.diff.is_same' => ['table table string', 'bool', ->(a, b, c) { ns::Diff.is_same(a, b, c) }],
      'delta.diff.summary' => ['table table string', 'list:int', ->(a, b, c) { ns::Diff.summary(a, b, c) }]
    }
  end

  def validate_table
    ns = HikariKit::Validate
    {
      'validate.rule.check_rules' => ['table', 'int', ->(a) { ns::RuleCheck.check_rules(a) }],
      'validate.rule.check_value' => [
        'string string list:string', 'int',
        ->(a, b, c) { ns::RuleCheck.check_value(a, b, c) }
      ],
      'validate.rule.reasons' => ['', 'table', -> { ns::RuleCheck.reasons() }],
      'validate.table.check' => ['table table string', 'table', ->(a, b, c) { ns::TableCheck.check(a, b, c) }],
      'validate.table.check_ref' => [
        'table list:string table list:string string', 'table',
        ->(a, b, c, d, e) { ns::TableCheck.check_ref(a, b, c, d, e) }
      ],
      'validate.table.check_rows' => [
        'table table string', 'table',
        ->(a, b, c) { ns::TableCheck.check_rows(a, b, c) }
      ],
      'validate.table.check_sum' => ['table table string', 'table', ->(a, b, c) { ns::TableCheck.check_sum(a, b, c) }],
      'validate.table.find_duplicates' => [
        'table list:string string', 'table',
        ->(a, b, c) { ns::TableCheck.find_duplicates(a, b, c) }
      ],
      'validate.table.summary' => ['table', 'table', ->(a) { ns::TableCheck.summary(a) }],
      'validate.value.compare_decimal' => ['string string', 'int', ->(a, b) { ns::ValueCheck.compare_decimal(a, b) }],
      'validate.value.is_charset' => ['string int', 'bool', ->(a, b) { ns::ValueCheck.is_charset(a, b) }],
      'validate.value.is_date' => ['string enum', 'bool', ->(a, b) { ns::ValueCheck.is_date(a, b) }],
      'validate.value.is_decimal' => ['string int int', 'bool', ->(a, b, c) { ns::ValueCheck.is_decimal(a, b, c) }],
      'validate.value.is_email' => ['string enum', 'bool', ->(a, b) { ns::ValueCheck.is_email(a, b) }],
      'validate.value.is_integer' => ['string', 'bool', ->(a) { ns::ValueCheck.is_integer(a) }],
      'validate.value.is_postal' => ['string enum', 'bool', ->(a, b) { ns::ValueCheck.is_postal(a, b) }],
      'validate.value.is_time' => ['string enum', 'bool', ->(a, b) { ns::ValueCheck.is_time(a, b) }],
      'validate.value.is_year_month' => ['string', 'bool', ->(a) { ns::ValueCheck.is_year_month(a) }],
      'validate.value.matches_mask' => ['string string', 'bool', ->(a, b) { ns::ValueCheck.matches_mask(a, b) }]
    }
  end

  EXPANSION_LOADERS_A = [
    %w[time time time_table],
    %w[dates_terms dates_terms dates_terms_table],
    %w[encoding encoding encoding_table],
    %w[text_check text_check text_check_table],
    %w[fixed fixed fixed_table],
    %w[csv csv csv_table],
    %w[numtext numtext numtext_table],
    %w[allocate allocate allocate_table],
    %w[decimal_format decimal_format decimal_format_table],
    %w[migrate migrate migrate_table],
    %w[codemap codemap codemap_table],
    %w[reconcile_totals reconcile_totals reconcile_totals_table],
    %w[delta delta delta_table],
    %w[validate validate validate_table]
  ].map { |n, f, b| [n, f, b.to_sym] }.freeze
end
