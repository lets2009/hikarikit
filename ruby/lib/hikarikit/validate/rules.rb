# frozen_string_literal: true

module HikariKit
  module Validate
    # 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（関数 id validate.rule.*）。仕様は 説明書_入力の検査モジュール.md
    module RuleCheck
      VC = ValueCheck
      REASONS = {
        101 => '必須項目が空です', 111 => '整数ではありません', 112 => '小数の形（桁数・小数点以下の桁数）が違います',
        113 => '日付として読めません', 114 => '時刻として読めません', 115 => '年月として読めません',
        116 => '真偽の値として読めません', 117 => '郵便番号の形ではありません', 118 => '電話番号として読めません',
        119 => 'メールアドレスの形ではありません', 120 => '使えない文字が含まれています',
        121 => 'CP932 で表せない文字が含まれています', 131 => '個人番号として正しくありません',
        132 => '法人番号として正しくありません', 133 => '適格請求書発行事業者の登録番号として正しくありません',
        134 => 'GTIN（JAN）として正しくありません', 135 => '検査数字（Luhn）が合いません', 141 => '長すぎます',
        142 => '短すぎます', 143 => '長さが決まりと違います', 151 => '最小値より小さいです', 152 => '最大値より大きいです',
        153 => '日付が早すぎます', 154 => '日付が遅すぎます', 161 => '形式（マスク）に合いません',
        162 => '先頭が決まりと違います', 163 => '末尾が決まりと違います', 171 => '選べる値にありません',
        172 => '使えない値です', 181 => '前の列が後の列より大きいです', 182 => '前の列が後の列以上です',
        183 => '2 つの列が同じではありません', 184 => '2 つの列が同じです', 185 => '値を比べられません',
        186 => '合計が各列の和と合いません', 187 => '合計が積と合いません',
        188 => '条件の列が決まった値のとき、必須の列が空です', 189 => 'どの列も空です（どれか 1 つは必要）',
        191 => '参照先にありません', 201 => '合計が明細の和と合いません', 202 => '明細に対応する合計がありません',
        203 => '金額として読めません'
      }.freeze

      def self.cd
        HikariKit::Number::CheckDigits
      end

      def self.len_of(v, unit)
        K.text_length(v, unit)
      rescue *CATCH
        nil
      end

      def self.date_iso(v)
        HikariKit::DatesText::DateText.parse_date(K.strip(v)).iso8601
      rescue *CATCH
        nil
      end

      def self.bool_ok?(v)
        !K.parse_bool(v).nil?
      rescue *CATCH
        false
      end

      def self.num_cmp(v, bound)
        K.dec_cmp(K.read_number(v, 0), bound)
      rescue *CATCH
        nil
      end

      I = ->(lo, hi, d = nil) { [:int, lo, hi, d] }
      SN = ->(d = nil) { [:str, d, false] }

      # 種類 => [引数の仕様, 理由の番号, 検査 f(値, 引数…) → 真なら合格]。in / notin は引数が 1 個以上の可変長
      RULES = {
        'required' => [[], 101, nil],
        'int' => [[], 111, ->(v) { VC.is_integer(v) }],
        'decimal' => [[I.call(1, 38), I.call(0, 38)], 112, ->(v, p, s) { VC.is_decimal(v, p, s) }],
        'date' => [[I.call(0, 2, 0)], 113, ->(v, m) { VC.is_date(v, m) }],
        'time' => [[I.call(0, 2, 0)], 114, ->(v, m) { VC.is_time(v, m) }],
        'yearmonth' => [[], 115, ->(v) { VC.is_year_month(v) }],
        'bool' => [[], 116, ->(v) { bool_ok?(v) }],
        'postal' => [[I.call(0, 1, 0)], 117, ->(v, m) { VC.is_postal(v, m) }],
        'phone' => [[], 118, ->(v) { HikariKit::Number::PhoneNumbers.valid_phone?(v) }],
        'email' => [[I.call(0, 1, 0)], 119, ->(v, m) { VC.is_email(v, m) }],
        'charset' => [[I.call(1, 2047)], 120, ->(v, c) { VC.is_charset(v, c) }],
        'cp932' => [[], 121, ->(v) { !len_of(v, 1).nil? }],
        'mynumber' => [[], 131, ->(v) { cd.valid_my_number?(v) }],
        'corpno' => [[], 132, ->(v) { cd.valid_corporate_number?(v) }],
        'invoice' => [[], 133, ->(v) { cd.valid_invoice_number?(v) }],
        'gtin' => [[], 134, ->(v) { cd.valid_gtin?(v) }],
        'luhn' => [[], 135, ->(v) { cd.valid_luhn?(v) }],
        'maxlen' => [[I.call(0, K::MAX_LEN), I.call(0, 2, 0)], 141, ->(v, n, u) { !len_of(v, u).nil? && len_of(v, u) <= n }],
        'minlen' => [[I.call(0, K::MAX_LEN), I.call(0, 2, 0)], 142, ->(v, n, u) { !len_of(v, u).nil? && len_of(v, u) >= n }],
        'len' => [[I.call(0, K::MAX_LEN), I.call(0, 2, 0)], 143, ->(v, n, u) { len_of(v, u) == n }],
        'min' => [[:dec], 151, ->(v, b) { [0, 1].include?(num_cmp(v, b)) }],
        'max' => [[:dec], 152, ->(v, b) { [-1, 0].include?(num_cmp(v, b)) }],
        'datemin' => [[:date], 153, ->(v, b) { !date_iso(v).nil? && date_iso(v) >= b }],
        'datemax' => [[:date], 154, ->(v, b) { !date_iso(v).nil? && date_iso(v) <= b }],
        'mask' => [[:mask], 161, ->(v, m) { VC.matches_mask(v, m) }],
        'prefix' => [[SN.call(nil)], 162, ->(v, p) { v.start_with?(p) }],
        'suffix' => [[SN.call(nil)], 163, ->(v, p) { v.end_with?(p) }],
        'in' => [[:list], 171, ->(v, *xs) { xs.include?(v) }],
        'notin' => [[:list], 172, ->(v, *xs) { !xs.include?(v) }]
      }.freeze

      module_function

      def norm_rule_params(kind, params)
        raise B.invalid(error_code: ErrorCodes::UNKNOWN_RULE) unless RULES.key?(kind)

        spec = RULES[kind][0]
        if spec == [:list]
          raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) if params.empty?

          return params.dup
        end
        raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) if params.length > spec.length

        out = []
        spec.each_with_index do |sp, i|
          if i >= params.length
            if sp.is_a?(Array) && sp[0] == :int && !sp[3].nil?
              out << sp[3]
              next
            end
            raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM)
          end
          p = params[i]
          if sp == :dec
            out << K.read_number(p, 0)
          elsif sp == :date
            raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) unless VC.date_parts(p, '-')

            out << p
          elsif sp == :mask
            VC.mask_parse(p)
            raise B.invalid(error_code: ErrorCodes::BAD_MASK) if p.empty?

            out << p
          elsif sp[0] == :int
            raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) if !K.isdig(p) || p.length > 9 || !(p.to_i >= sp[1] && p.to_i <= sp[2])

            out << p.to_i
          else
            raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) if p.empty? && !sp[2]

            out << p
          end
        end
        raise B.invalid(error_code: ErrorCodes::BAD_RULE_PARAM) if kind == 'decimal' && out[1] > out[0]

        out
      end

      def run_rule(kind, v, p)
        RULES[kind][2].call(v, *p)
      end

      def prep_rules(rules)
        raise B.range_error(error_code: ErrorCodes::TOO_MANY_RULES) if rules.length > 10_000

        cols = {}
        rules.each_with_index do |r, idx|
          w = "rules:#{idx + 1}"
          raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.length < 2 || !K.isdig(r[0]) || r[0].length > 4 || r[0][0] == '0' || r[0].to_i > K::MAX_COLS

          begin
            p = norm_rule_params(r[1], r[2..])
          rescue *CATCH => e
            raise B.invalid(w, error_code: e.kind == :invalid ? e.error_code : ErrorCodes::BAD_RULE_ROW)
          end
          (cols[r[0].to_i] ||= []) << [r[1], p]
        end
        cols
      end

      # 理由の番号と日本語の一覧
      def reasons
        REASONS.keys.sort.map { |k| [k.to_s, REASONS[k]] }
      end

      # 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）
      def check_value(text, kind, params)
        p = norm_rule_params(kind, params)
        return (K.strip(text).empty? ? 101 : 0) if kind == 'required'
        return 0 if K.strip(text).empty?

        begin
          ok = run_rule(kind, text, p)
        rescue *CATCH
          ok = false  # nocov: 各規則の関数が読み取りの失敗を自分で偽にするので、ここまで例外は来ない
        end
        ok ? 0 : RULES[kind][1]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RULE_CHECK_VALUE, [text, kind, params])
        raise
      end

      # 検査の定義の誤りを調べる
      def check_rules(rules)
        prep_rules(rules)
        rules.length
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RULE_CHECK_RULES, [rules])
        raise
      end
    end
  end
end
