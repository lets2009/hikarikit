# frozen_string_literal: true

module HikariKit
  module Numtext
    B = HikariKit::Bizcore
    AMOUNT_LIMIT = 10**15
    FIXED_LIMIT = 10**18
    TEXT_MAX = 100
    RUN_INT_MAX = 18
    RUN_FRAC_AMOUNT = 6
    RUN_FRAC_FIXED = 18
    SPACES = ' 　'
    NUM_BODY = '(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?'
    NUM_FULL = /\A#{NUM_BODY}\z/.freeze
    NUM_AT = /\G#{NUM_BODY}/.freeze
    NEG_MARKS = %w[- ▲ △].freeze
    SIGNS = %w[- + ▲ △].freeze

    # 読み書きの内部の部品
    module Util
      module_function

      def check_mode(mode)
        raise B.invalid(nil, '端数処理の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) if !mode.is_a?(Integer) || mode.negative? || mode > 3
      end

      def check_enum(v, n)
        raise B.invalid(nil, '番号が不正です', error_code: ComErrorCodes::BAD_ENUM) if !v.is_a?(Integer) || v.negative? || v >= n
      end

      def strip_s(t)
        t.gsub(/\A[ 　]+|[ 　]+\z/, '')
      end

      def lstrip_s(t)
        t.sub(/\A[ 　]+/, '')
      end

      def rstrip_s(t)
        t.sub(/[ 　]+\z/, '')
      end

      # 全角英数・記号と全角の空白を半角にする。さらに − を -、￥ を ¥ にする
      def to_half(s)
        B.fullwidth_ascii_to_half(s).gsub('−', '-').gsub('￥', '¥')
      end

      # 符号・かっこ・通貨記号・円 を取り除いて [本体, 負か] を返す。読めなければ !PARSE
      def strip_wrappers(text)
        raise B.parse_error('文字列が長すぎます', error_code: ErrorCodes::TEXT_TOO_LONG) if text.length > TEXT_MAX

        t = strip_s(to_half(text))
        signs = []
        if t.start_with?('(') && t.end_with?(')') && t.length >= 2
          signs << '('
          t = strip_s(t[1...-1])
        end
        if !t.empty? && SIGNS.include?(t[0])
          signs << t[0]
          t = lstrip_s(t[1..])
        end
        cur = false
        if t.start_with?('¥')
          cur = true
          t = lstrip_s(t[1..])
        end
        if !t.empty? && SIGNS.include?(t[0])
          signs << t[0]
          t = lstrip_s(t[1..])
        end
        if t.end_with?('円')
          raise B.parse_error('¥ と 円 が両方あります', error_code: ErrorCodes::CURRENCY_MARK_CONFLICT) if cur

          t = rstrip_s(t[0...-1])
        end
        raise B.parse_error('符号が 2 つあります', error_code: ErrorCodes::TOO_MANY_SIGNS) if signs.length > 1

        [t, !signs.empty? && (['('] + NEG_MARKS).include?(signs[0])]
      end

      # 数字の並び（桁区切り・小数点あり）→ [整数部と小数部をつなげた整数, 小数部の桁数]。桁数の上限超過は flags に記録（あとで !RANGE）
      def num_value(matched, frac_max, flags)
        s = matched.delete(',')
        ip, _, fp = s.partition('.')
        if ip.length > RUN_INT_MAX || fp.length > frac_max
          flags << true
          return [0, 0]
        end
        [(ip + fp).to_i, fp.length]
      end

      # 3 桁区切り（1,234,567）
      def commas(n)
        n.to_s.reverse.scan(/\d{1,3}/).join(',').reverse
      end
    end
  end
end
