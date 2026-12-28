# frozen_string_literal: true

module HikariKit
  module Migrate
    # 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のモジュール）。
    #
    # 数のゆれの読み取り（read_number）・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
    # 浮動小数点は使わない。エラーは Bizcore::Error（日付の部品のエラー Dates::DateError はそのまま通す）。
    module Core
      B = HikariKit::Bizcore
      MAX_ROWS = 2_000_000
      MAX_COLS = 1000
      MAX_LEN = 1_000_000
      MAX_DIGITS = 38
      MAX_SCALE_SUM = 9
      I63 = (1 << 63) - 1
      MAX_LIST = 1_000_000
      WS_RE = /\A[ \t\r\n　]+|[ \t\r\n　]+\z/.freeze

      # 実行役の取り決めで !RANGE などに書き直されるエラー（このモジュールの例外と、日付の部品の例外）
      CATCH = [HikariKit::Bizcore::Error, HikariKit::Dates::DateError].freeze

      BLANK_TOKENS = ['', 'null', 'nil', 'n/a', '-', '--', '\\n'].freeze
      TRUE_TOKENS = %w[1 y yes true t on 有 有り あり ○ 〇 ◯ ◎ はい 要 真].freeze
      FALSE_TOKENS = %w[0 n no false f off 無 無し なし × ✕ いいえ 不要 偽].freeze

      module_function

      # エラーを実行役の書き方（!INVALID@場所 など）にする
      def code_of(e)
        "!#{e.kind.to_s.upcase}#{e.respond_to?(:where) && !e.where.nil? ? "@#{e.where}" : ''}"
      end

      # 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
      # !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（場所 @ は !INVALID だけ）
      def at(e, where)
        kind = e.kind
        code = e.error_code
        return B::Error.new(:range, '', error_code: code) if kind == :range

        if kind == :parse
          # 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
          kind = :invalid
          code = ErrorCodes::CELL_UNREADABLE
        end
        B::Error.new(kind, '', where, error_code: code)
      end

      # 既存のモジュールの関数を呼ぶ。そのモジュールの例外（ArgumentError の仲間）は !INVALID にする（日付・このモジュールの例外はそのまま）
      def lib(callable, *args)
        callable.call(*args)
      rescue *CATCH
        raise
      rescue ArgumentError => e
        raise B.invalid(error_code: e.respond_to?(:error_code) ? e.error_code : nil) # そのモジュールの番号をそのまま引き継ぐ
      end

      def fold_width(s)
        B.fullwidth_ascii_to_half(s)
      end

      def parse_opts(spec, allowed, required = [])
        B.parse_spec(spec, allowed, required)
      end

      # spec の整数。無ければ default。形・範囲の誤りは !INVALID@名前
      def opt_int(o, name, lo, hi, default)
        B.spec_int(o, name, lo, hi, default)
      end

      # 1,3,5 の列番号の並び（1〜1000・重なりなし）。無ければ nil。誤りは !INVALID@名前
      def opt_cols(o, name, maxn = 100)
        return nil unless o.key?(name)

        parse_cols(o[name], name, maxn)
      end

      def isdig(s)
        B.ascii_digits?(s)
      end

      def strip(s)
        s.gsub(WS_RE, '')
      end

      def ascii_lower(s)
        s.gsub(/[A-Z]/) { |c| (c.ord + 32).chr }
      end

      # 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）
      def fold_key(s, flags)
        s = fold_width(s) if (flags & 2) != 0
        s = strip(s) if (flags & 1) != 0
        s = ascii_lower(s) if (flags & 4) != 0
        s
      end

      def parse_cols(v, where, maxn = 100)
        parts = B.split_all(v, ',')
        raise B.invalid(where, error_code: ErrorCodes::BAD_COLUMN_LIST) if parts.length > maxn

        out = []
        parts.each do |p|
          raise B.invalid(where, error_code: ErrorCodes::BAD_COLUMN_LIST) if !isdig(p) || p.length > 4 || p[0] == '0'

          n = p.to_i
          raise B.invalid(where, error_code: ErrorCodes::BAD_COLUMN_LIST) if n < 1 || n > MAX_COLS || out.include?(n)

          out << n
        end
        out
      end

      def check_table(t)
        raise B.range_error(error_code: ErrorCodes::TOO_MANY_ROWS) if t.length > MAX_ROWS
      end

      # 1 始まりの列番号のセル。行が短ければ空
      def cell(row, c)
        c <= row.length ? row[c - 1] : ''
      end

      def width(t)
        t.map(&:length).max || 0
      end

      def need_col(c, _ncols = nil)
        raise B.invalid(error_code: ErrorCodes::BAD_COLUMN_NUMBER) if c < 1
        raise B.range_error(error_code: ErrorCodes::COLUMN_TOO_LARGE) if c > MAX_COLS

        c
      end

      # ---- 10 進数（整数部 × 10^-scale の整数で持つ）

      # 数のゆれを読んで [符号つき整数, 小数点以下の桁数] にする。読めないと !PARSE、桁が 38 を超えると !RANGE。
      # mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす
      def read_number(text, mode = 0)
        s = fold_width(text)
        s = s.gsub('－', '-').gsub('−', '-').gsub('￥', '¥').gsub('，', ',')
        s = strip(s)
        neg = 0
        if s.start_with?('(') && s.end_with?(')') && s.length >= 2
          neg += 1
          s = strip(s[1...-1])
        end
        if ['△', '▲'].include?(s[0, 1])
          neg += 1
          s = strip(s[1..])
        end
        if ['+', '-'].include?(s[0, 1])
          neg += 1 if s[0] == '-'
          s = strip(s[1..])
        end
        if s[0, 1] == '¥'
          s = strip(s[1..])
          if ['+', '-'].include?(s[0, 1])
            neg += 1 if s[0] == '-'
            s = strip(s[1..])
          end
        end
        s = strip(s[0...-1]) if s.end_with?('円')
        if s.end_with?('-')
          neg += 1
          s = strip(s[0...-1])
        end
        raise B.parse_error(error_code: ErrorCodes::NUMBER_UNREADABLE) if neg > 1 || s.empty?

        if s.include?('.')
          ip, _, fp = s.partition('.')
          raise B.parse_error(error_code: ErrorCodes::NUMBER_UNREADABLE) unless isdig(fp)
        else
          ip = s
          fp = ''
        end
        if ip.include?(',')
          g = ip.split(',', -1)
          raise B.parse_error(error_code: ErrorCodes::NUMBER_UNREADABLE) unless g[0].length.between?(1, 3) && g[1..].all? { |x| x.length == 3 } && g.all? { |x| isdig(x) }

          ip = g.join
        end
        raise B.parse_error(error_code: ErrorCodes::NUMBER_UNREADABLE) unless isdig(ip)

        ip = ip.sub(/\A0+/, '')
        ip = '0' if ip.empty?
        if mode == 2
          fp = fp.sub(/0+\z/, '')
        elsif mode == 1
          raise B.invalid(error_code: ErrorCodes::NOT_WHOLE_NUMBER) unless fp.delete('0').empty?

          fp = ''
        end
        raise B.range_error(error_code: ErrorCodes::NUMBER_TOO_LONG) if (ip == '0' ? 0 : ip.length) + fp.length > MAX_DIGITS

        v = (ip + fp).to_i
        [neg.positive? && v != 0 ? -v : v, fp.length]
      end

      def fmt_dec(v, scale)
        a = v.abs
        s = a.to_s.rjust(scale + 1, '0')
        body = scale.zero? ? s : "#{s[0...-scale]}.#{s[-scale..]}"
        v.negative? ? "-#{body}" : body
      end

      def rescale(v, s, new, mode)
        return v * (10**(new - s)) if new >= s

        B.round_div(v, 10**(s - new), mode)
      end

      def ndigits(v)
        v.abs.to_s.length
      end

      def dec_cmp(a, b)
        va, sa = a
        vb, sb = b
        s = [sa, sb].max
        (va * (10**(s - sa))) <=> (vb * (10**(s - sb)))
      end

      # ---- 空・真偽のゆれ
      def tok(s)
        ascii_lower(strip(fold_width(s)))
      end

      def blank?(text)
        BLANK_TOKENS.include?(tok(text))
      end

      def parse_bool(text)
        t = tok(text)
        return nil if BLANK_TOKENS.include?(t)
        return true if TRUE_TOKENS.include?(t)
        return false if FALSE_TOKENS.include?(t)

        raise B.invalid(error_code: ErrorCodes::BAD_BOOL)
      end

      # ---- 長さ・文字
      def char_len(c, unit)
        return 1 if unit.zero?

        o = c.ord
        if unit == 2
          return 1 if o < 0x80
          return 2 if o < 0x800

          return o < 0x10000 ? 3 : 4
        end
        raise B.invalid(error_code: ErrorCodes::CHAR_NOT_CP932) unless HikariKit::Text::Cp932.cp932_char?(o)

        o <= 0x7F || (o >= 0xFF61 && o <= 0xFF9F) ? 1 : 2
      end

      def text_length(s, unit)
        s.each_char.sum { |c| char_len(c, unit) }
      end

      # サロゲートを含む（正しい UTF-8 でない）文字列は !INVALID
      def surrogate_free(s)
        raise B.invalid(error_code: ErrorCodes::SURROGATE_CHAR) unless s.valid_encoding?
      end

      # [整数, 桁数] の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
      # check なら合計が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる）
      def sum_scaled(vals, check = true)
        sc = vals.map { |_, s| s }.max || 0
        raise B.range_error(error_code: ErrorCodes::SCALE_TOO_LARGE) if sc > MAX_SCALE_SUM

        total = 0
        vals.each { |v, s| total += v * (10**(sc - s)) }
        raise B.range_error(error_code: ErrorCodes::SUM_OUT_OF_RANGE) if check && total.abs > I63

        [total, sc]
      end

      def data_rows(table, header)
        check_table(table)
        table.each_with_index.map { |r, i| [i + 1, r] }.reject { |i, _| header && i == 1 }
      end
    end
  end
end
