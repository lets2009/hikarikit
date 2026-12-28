# frozen_string_literal: true

module HikariKit
  module Allocate
    B = HikariKit::Bizcore
    AMOUNT_LIMIT = 10**15
    FIXED_LIMIT = 10**18
    LIST_MAX = 1000

    # allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）
    module Util
      module_function

      # 列挙の番号（0〜n−1）。外は !INVALID
      def check_enum(v, n)
        raise B.invalid(nil, '番号が不正です', error_code: ComErrorCodes::BAD_ENUM) if !v.is_a?(Integer) || v.negative? || v >= n

        v
      end

      # long の一覧の要素の −2^63 は !INVALID
      def check_longs(xs)
        xs.each { |x| B.check_long_arg(x) }
        xs
      end

      # 一覧・表の件数の上限（1000）。超えたら !RANGE
      def need_items(xs)
        raise B.range_error("件数が多すぎます（#{LIST_MAX} 件まで）", error_code: B::ErrorCodes::TOO_MANY_ITEMS) if xs.length > LIST_MAX

        xs
      end

      # 小数の文字列 → [符号つきの整数, 小数点以下の桁数]。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE
      def parse_dec(s, max_digits = 18, max_frac = 9)
        v, frac = B.parse_decimal_parts(s)
        digits = s.length - (s.start_with?('-') ? 1 : 0) - (s.include?('.') ? 1 : 0)
        raise B.range_error('桁数が多すぎます', error_code: B::ErrorCodes::DECIMAL_TOO_LONG) if frac > max_frac || digits > max_digits

        [v, frac]
      end

      def parse_dec_list(items, max_digits = 18, max_frac = 9)
        need_items(items)
        items.map { |x| parse_dec(x, max_digits, max_frac) }
      end

      # 金額（円）の絶対値が 10^15 未満か。外は !RANGE
      def amount_ok(a)
        raise B.range_error('金額が範囲の外です', error_code: ErrorCodes::AMOUNT_OUT_OF_RANGE) if a.abs >= AMOUNT_LIMIT

        a
      end

      # 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）
      def fmt_dec_checked(u, scale)
        raise B.range_error('結果が範囲の外です', error_code: ErrorCodes::RESULT_OUT_OF_RANGE) if u.abs >= FIXED_LIMIT

        B.format_decimal(u, scale)
      end
    end
  end
end
