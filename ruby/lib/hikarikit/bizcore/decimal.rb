# frozen_string_literal: true

module HikariKit
  module Bizcore
    DEC_RE = /\A(-?)([0-9]+)(?:\.([0-9]+))?\z/.freeze

    module_function

    # 小数の文字列 → [符号つきの整数, 小数点以下の桁数]。形の誤りは !INVALID@where
    def parse_decimal_parts(s, where = nil)
      m = s.is_a?(String) ? DEC_RE.match(s) : nil
      raise invalid(where, '小数ではありません', error_code: ErrorCodes::NOT_DECIMAL) unless m

      frac = m[3] || ''
      v = (m[2] + frac).to_i
      [m[1].empty? ? v : -v, frac.length]
    end

    # 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allow_neg でないとき）・小数点以下が scale 桁を超える・
    # 整数部（先頭の 0 を除く）が max_int_digits 桁を超えるときは !INVALID@where
    def parse_decimal(s, scale, allow_neg = false, where = nil, max_int_digits = nil)
      m = s.is_a?(String) ? DEC_RE.match(s) : nil
      raise invalid(where, '小数ではありません', error_code: ErrorCodes::NOT_DECIMAL) if m.nil? || (!m[1].empty? && !allow_neg)

      ip = m[2]
      fp = m[3] || ''
      raise invalid(where, '小数点以下の桁が多すぎます', error_code: ErrorCodes::TOO_MANY_DECIMALS) if fp.length > scale
      raise invalid(where, '桁が多すぎます', error_code: ErrorCodes::TOO_MANY_INT_DIGITS) if max_int_digits && ip.sub(/\A0+/, '').length > max_int_digits

      v = ip.to_i * (10**scale) + (fp.empty? ? 0 : fp.ljust(scale, '0').to_i)
      m[1].empty? ? v : -v
    end

    # 10^scale 倍の整数 v を小数の文字列にする。trim なら小数点以下の末尾の 0 を省く。0 は符号を付けない
    def format_decimal(v, scale, trim = false)
      neg = v.negative?
      a = neg ? -v : v
      if scale <= 0
        s = a.to_s
      else
        ip, fp = a.divmod(10**scale)
        f = fp.to_s.rjust(scale, '0')
        f = f.sub(/0+\z/, '') if trim
        s = ip.to_s + (f.empty? ? '' : ".#{f}")
      end
      neg && a != 0 ? "-#{s}" : s
    end
  end
end
