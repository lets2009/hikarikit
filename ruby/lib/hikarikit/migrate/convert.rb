# frozen_string_literal: true

module HikariKit
  module Migrate
    # 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（仕様は 説明書_データ移行モジュール.md）。
    # 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
    module MigrateConvert
      B = HikariKit::Bizcore
      K = Core
      MV = MigrateValue
      REQ = nil
      CATCH = Core::CATCH

      # 引数の仕様: I 整数（下・上・既定）・S 文字列（空を許す）・SN 文字列（空は不可）・E 候補から選ぶ
      SPEC_I = ->(lo, hi, d = nil) { [:int, lo, hi, d] }
      SPEC_S = ->(d = nil) { [:str, d, true] }
      SPEC_SN = ->(d = nil) { [:str, d, false] }
      SPEC_E = ->(cands, d = nil) { [:enum, cands, d] }

      LIMIT_KINDS = { 'chars' => 1, 'cp932' => 1, 'utf8' => 1, 'decimal' => 2, 'int' => 2 }.freeze

      module_function

      def parse_date(t)
        HikariKit::DatesText::DateText.parse_date(K.strip(t))
      end

      def nay(name)
        ->(t, *a) { K.lib(HikariKit::Nayose.method(name), t, *a) }
      end

      def k_wareki_format(t, style)
        d = parse_date(t)
        K.lib(HikariKit::Dates::Wareki.method(:format), d, HikariKit::Dates::Wareki::STYLES[style])
      end

      # 変換の種類: [引数の仕様, 読み取りの種類か, 関数]
      KINDS = {
        'copy' => [[], false, ->(t) { t }],
        'trim' => [[], false, ->(t) { K.strip(t) }],
        'const' => [[SPEC_S.call(REQ)], false, ->(_t, v) { v }],
        'default' => [[SPEC_S.call(REQ)], false, ->(t, v) { K.blank?(t) ? v : t }],
        'blank' => [[], false, ->(t) { K.blank?(t) ? '' : t }],
        'upper' => [[], false, ->(t) { t.gsub(/[a-z]/) { |c| (c.ord - 32).chr } }],
        'lower' => [[], false, ->(t) { K.ascii_lower(t) }],
        'substr' => [[SPEC_I.call(1, K::MAX_LEN), SPEC_I.call(0, K::MAX_LEN)], false, ->(t, a, n) { MV.substr(t, a, n) }],
        'split' => [[SPEC_SN.call(REQ), SPEC_I.call(1, K::MAX_LEN)], false, ->(t, d, i) { MV.split_part(t, d, i) }],
        'pad' => [[SPEC_I.call(0, K::MAX_LEN), SPEC_S.call('0'), SPEC_E.call(%w[L R], 'L')], false,
                  ->(t, w, fch, side) { MV.pad(t, w, fch, side == 'L' ? 0 : 1) }],
        'replace' => [[SPEC_SN.call(REQ), SPEC_S.call(REQ)], false, ->(t, a, b) { t.gsub(a) { b } }],
        'digits' => [[], false, ->(t) { K.fold_width(t).gsub(/[^0-9]/, '') }],
        'fit' => [[SPEC_I.call(1, K::MAX_LEN), SPEC_E.call(%w[chars cp932 utf8], 'chars'), SPEC_E.call(%w[cut error], 'cut')], false,
                  ->(t, mx, unit, mode) { MV.fit_text(t, mx, %w[chars cp932 utf8].index(unit), %w[cut error].index(mode)) }],
        'bool' => [[SPEC_S.call('true'), SPEC_S.call('false')], true, ->(t, yes, no) { K.parse_bool(t) ? yes : no }],
        'number' => [[SPEC_I.call(0, 2, 0)], true, ->(t, mode) { MV.parse_number(t, mode) }],
        'scale' => [[SPEC_I.call(0, 18), SPEC_I.call(0, 3, 1)], true, ->(t, s, m) { MV.set_scale(t, s, m) }],
        'decimal' => [[SPEC_I.call(1, 38), SPEC_I.call(0, 38), SPEC_I.call(0, 3, 1)], true, ->(t, p, s, m) { MV.fit_decimal(t, p, s, m) }],
        'int' => [[SPEC_E.call(%w[8 16 32 64], '64'), SPEC_E.call(%w[0 1], '1')], true,
                  ->(t, b, sg) { MV.fit_int(t, b.to_i, sg == '1') }],
        'date' => [[], true, ->(t) { parse_date(t).iso8601 }],
        'wareki' => [[], true, ->(t) { K.lib(HikariKit::Dates::Wareki.method(:parse), K.strip(t)).iso8601 }],
        'date_format' => [[SPEC_SN.call(REQ)], true, ->(t, p) { HikariKit::DatesText::DateText.format_date(parse_date(t), p) }],
        'year_month' => [[], true, ->(t) { HikariKit::DatesText::DateText.parse_year_month(K.strip(t)) }],
        'wareki_format' => [[SPEC_I.call(0, 3, 0)], true, ->(t, s) { k_wareki_format(t, s) }],
        'hankaku' => [[SPEC_I.call(0, 15, 15)], false, ->(t, f) { K.lib(HikariKit::Text::Kana.method(:to_hankaku), t, f) }],
        'zenkaku' => [[SPEC_I.call(0, 15, 15)], false, ->(t, f) { K.lib(HikariKit::Text::Kana.method(:to_zenkaku), t, f) }],
        'hira2kata' => [[], false, ->(t) { K.lib(HikariKit::Text::Kana.method(:hiragana_to_katakana), t) }],
        'kata2hira' => [[], false, ->(t) { K.lib(HikariKit::Text::Kana.method(:katakana_to_hiragana), t) }],
        'nayose_text' => [[SPEC_I.call(0, 255, 63)], false, nay(:normalize_text)],
        'nayose_company' => [[SPEC_I.call(0, 255, 63), SPEC_I.call(0, 2, 0)], false, nay(:normalize_company)],
        'nayose_person' => [[SPEC_I.call(0, 255, 63)], false, nay(:normalize_person)],
        'nayose_kana' => [[SPEC_I.call(0, 255, 63)], false, nay(:normalize_kana)],
        'nayose_address' => [[SPEC_I.call(0, 255, 63)], false, nay(:normalize_address)],
        'kanji' => [[], false, nay(:standard_kanji)],
        'phone' => [[], true, ->(t) { K.lib(HikariKit::Number::PhoneNumbers.method(:format_phone), K.strip(t)) }],
        'postal' => [[], true, ->(t) { K.lib(HikariKit::Number::PhoneNumbers.method(:format_postal_code), K.strip(t)) }],
        'cp932_safe' => [[], false, ->(t) { K.lib(HikariKit::Text::Cp932.method(:to_cp932_safe), t) }],
        'code_normalize' => [[], false, ->(t) { K.lib(HikariKit::Number::CheckDigits.method(:normalize), t) }],
        'concat' => [[SPEC_S.call('')], false, nil]
      }.freeze

      # 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID
      def norm_params(kind, params)
        raise B.invalid(error_code: ErrorCodes::BAD_PARAM) unless KINDS.key?(kind)

        spec = KINDS[kind][0]
        raise B.invalid(error_code: ErrorCodes::BAD_PARAM) if params.length > spec.length

        out = []
        spec.each_with_index do |sp, i|
          if i < params.length
            p = params[i]
            case sp[0]
            when :int
              raise B.invalid(error_code: ErrorCodes::BAD_PARAM) if !K.isdig(p) || p.length > 9 || !(p.to_i >= sp[1] && p.to_i <= sp[2])

              out << p.to_i
            when :enum
              raise B.invalid(error_code: ErrorCodes::BAD_PARAM) unless sp[1].include?(p)

              out << p
            else
              raise B.invalid(error_code: ErrorCodes::BAD_PARAM) if p.empty? && !sp[2]

              out << p
            end
          else
            d = sp[0] == :int ? sp[3] : (sp[0] == :enum ? sp[2] : sp[1])
            raise B.invalid(error_code: ErrorCodes::BAD_PARAM) if d.nil?

            out << d
          end
        end
        raise B.invalid(error_code: ErrorCodes::BAD_PARAM) if kind == 'decimal' && out[1] > out[0]

        out
      end

      def convert_value(text, kind, params)
        p = norm_params(kind, params)
        fn = KINDS[kind][2]
        raise B.invalid(error_code: ErrorCodes::CONCAT_NEEDS_TABLE) if fn.nil?
        return '' if KINDS[kind][1] && K.blank?(text)

        K.surrogate_free(text)
        fn.call(text, *p)
      end

      # ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
      def prep_defs(defs, ncols)
        raise B.range_error(error_code: ErrorCodes::TOO_MANY_RULES) if defs.length > K::MAX_COLS
        raise B.invalid('defs:0', error_code: ErrorCodes::EMPTY_DEFS) if defs.empty?

        rules = []
        defs.each_with_index do |r, idx|
          w = "defs:#{idx + 1}"
          raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_ROW) if r.length < 3

          name, src, kind = r[0], r[1], r[2]
          raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_ROW) unless KINDS.key?(kind)

          srcs = []
          if src == '0'
            raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_ROW) if kind != 'const'
          else
            parts = B.split_all(src, '+')
            raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_ROW) if parts.length > 1 && kind != 'concat'

            parts.each do |p|
              raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_SOURCE) if !K.isdig(p) || p.length > 4 || p[0] == '0' || p.to_i > K::MAX_COLS
              raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_SOURCE) if ncols.positive? && p.to_i > ncols

              srcs << p.to_i
            end
            raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_SOURCE) if parts.length > K::MAX_LEN
          end
          raise B.invalid(w, error_code: ErrorCodes::BAD_DEF_ROW) if kind == 'const' && src != '0' && srcs.length != 1 # nocov: const で src が 0 でないとき、+ 連結は上で弾かれ srcs は必ず 1 つ

          begin
            params = norm_params(kind, r[3..])
          rescue *CATCH => e
            raise B.invalid(w, error_code: e.respond_to?(:error_code) ? e.error_code : nil) # 引数の誤りの番号を引き継ぐ
          end
          rules << [name, srcs, kind, params]
        end
        rules
      end

      def apply_rule(row, rule)
        _name, srcs, kind, params = rule
        if kind == 'concat'
          srcs.each { |c| K.surrogate_free(K.cell(row, c)) }
          return srcs.map { |c| K.cell(row, c) }.join(params[0])
        end
        text = srcs.empty? ? '' : K.cell(row, srcs[0])
        spec = KINDS[kind]
        return '' if spec[1] && K.blank?(text)

        K.surrogate_free(text)
        spec[2].call(text, *params)
      end

      def convert_table(table, rules, header, on_error, errs)
        K.check_table(table)
        out = []
        out << rules.map { |r| r[0] } if header == 1 && !table.empty?
        table.each_with_index do |row, i|
          ri = i + 1
          next if header == 1 && ri == 1

          new = []
          rules.each_with_index do |rule, kk|
            k = kk + 1
            begin
              new << apply_rule(row, rule)
            rescue *CATCH => e
              unless errs.nil?
                src = rule[1].empty? ? '' : K.cell(row, rule[1][0]) # nocov: 元の列の無い規則（const）は変換で失敗しない
                errs << [ri.to_s, k.to_s, rule[0], K.code_of(e), src]
              end
              raise K.at(e, "#{ri}:#{k}") if errs.nil? && on_error.zero?

              if on_error == 2 && !rule[1].empty?
                new << K.cell(row, rule[1][0])
              else
                new << ''
              end
            end
          end
          out << new
        end
        out
      end

      def conv_opts(options)
        o = K.parse_opts(options, %w[header on_error])
        [K.opt_int(o, 'header', 0, 1, 0), K.opt_int(o, 'on_error', 0, 2, 0)]
      end

      def prep_limits(limits)
        raise B.range_error(error_code: ErrorCodes::TOO_MANY_RULES) if limits.length > K::MAX_COLS

        out = []
        limits.each_with_index do |r, idx|
          w = "limits:#{idx + 1}"
          raise B.invalid(w, error_code: ErrorCodes::BAD_LIMIT_ROW) if r.length < 3 || !K.isdig(r[0]) || r[0].length > 4 || r[0][0] == '0' || r[0].to_i > K::MAX_COLS

          k = r[1]
          raise B.invalid(w, error_code: ErrorCodes::BAD_LIMIT_ROW) if !LIMIT_KINDS.key?(k) || r.length != 2 + LIMIT_KINDS[k] || !r[2..].all? { |x| K.isdig(x) && x.length <= 9 }

          a = r[2..].map(&:to_i)
          raise B.invalid(w, error_code: ErrorCodes::BAD_LIMIT_ROW) if %w[chars cp932 utf8].include?(k) && !(a[0] >= 1 && a[0] <= K::MAX_LEN)
          raise B.invalid(w, error_code: ErrorCodes::BAD_LIMIT_ROW) if k == 'decimal' && !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0])
          raise B.invalid(w, error_code: ErrorCodes::BAD_LIMIT_ROW) if k == 'int' && !([8, 16, 32, 64].include?(a[0]) && [0, 1].include?(a[1]))

          out << [r[0].to_i, k, a]
        end
        out
      end

      # 値を 1 つ、名前で選んだ変換にかける
      def value(text, kind, params)
        convert_value(text, kind, params)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_VALUE, [text, kind, params])
        raise
      end

      # 変換の種類の一覧
      def kinds
        KINDS.keys.sort
      end

      # 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する
      def apply(table, defs, options)
        header, on_error = conv_opts(options)
        rules = prep_defs(defs, K.width(table))
        convert_table(table, rules, header, on_error, nil)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_APPLY, [table, defs, options])
        raise
      end

      # 変換の定義の誤りを調べる
      def check_defs(defs, ncols)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if ncols.negative?

        prep_defs(defs, ncols).length
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_CHECK_DEFS, [defs, ncols])
        raise
      end

      # 変換で誤りになったセルの一覧
      def errors(table, defs, options)
        header, = conv_opts(options)
        rules = prep_defs(defs, K.width(table))
        errs = []
        convert_table(table, rules, header, 1, errs)
        errs
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_ERRORS, [table, defs, options])
        raise
      end

      # 表の 1 列だけを変換する
      def apply_column(table, col, kind, params, options)
        header, on_error = conv_opts(options)
        K.need_col(col)
        norm_params(kind, params)
        raise B.invalid(error_code: ErrorCodes::CONCAT_NEEDS_TABLE) if KINDS[kind][2].nil?

        K.check_table(table)
        out = []
        table.each_with_index do |row0, i|
          ri = i + 1
          row = row0.dup
          unless header == 1 && ri == 1
            text = K.cell(row, col)
            begin
              v = convert_value(text, kind, params)
            rescue *CATCH => e
              raise K.at(e, "#{ri}:#{col}") if on_error.zero?

              v = on_error == 2 ? text : ''
            end
            row.concat([''] * (col - row.length)) if col > row.length
            row[col - 1] = v
          end
          out << row
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_APPLY_COLUMN, [table, col, kind, params, options])
        raise
      end

      # 桁あふれ・文字数あふれのセルを探す
      def find_overflow(table, limits, options)
        o = K.parse_opts(options, ['header'])
        header = K.opt_int(o, 'header', 0, 1, 0)
        lim = prep_limits(limits)
        K.check_table(table)
        out = []
        table.each_with_index do |row, i|
          ri = i + 1
          next if header == 1 && ri == 1

          lim.each do |col, k, a|
            t = K.cell(row, col)
            next if K.blank?(t) && %w[decimal int].include?(k)
            next if t.empty? && %w[chars cp932 utf8].include?(k)

            if %w[chars cp932 utf8].include?(k)
              unit = %w[chars cp932 utf8].index(k)
              begin
                n = K.text_length(t, unit)
              rescue *CATCH
                out << [ri.to_s, col.to_s, k, '-', a[0].to_s]
                next
              end
              out << [ri.to_s, col.to_s, k, n.to_s, a[0].to_s] if n > a[0]
            elsif k == 'decimal'
              begin
                MV.fit_decimal(t, a[0], a[1], 0)
              rescue *CATCH
                out << [ri.to_s, col.to_s, k, t, "#{a[0]},#{a[1]}"]
              end
            else
              begin
                MV.fit_int(t, a[0], a[1] == 1)
              rescue *CATCH
                out << [ri.to_s, col.to_s, k, t, (a[1].zero? ? 'u' : 's') + a[0].to_s]
              end
            end
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_FIND_OVERFLOW, [table, limits, options])
        raise
      end
    end
  end
end
