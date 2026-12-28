# frozen_string_literal: true

module HikariKit
  module DecimalFormat
    B = HikariKit::Bizcore
    MAX_DIGITS = 18
    MAX_PACKED_BYTES = 16
    MAX_ZONED_BYTES = 31

    # 共通の内部の部品
    module Util
      module_function

      def check_digits(digits)
        raise B.invalid(nil, '桁数が 1〜18 の外です', error_code: ErrorCodes::BAD_DIGIT_COUNT) if digits < 1 || digits > MAX_DIGITS
      end

      def check_enum(v, n)
        raise B.invalid(nil, '番号が不正です', error_code: ComErrorCodes::BAD_ENUM) if !v.is_a?(Integer) || v.negative? || v >= n
      end

      # 書き込む値 → [絶対値, 負か]。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）
      def store_magnitude(value, digits, signed, overflow)
        raise B.invalid(nil, 'あふれの扱いの番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(overflow)

        lim = 10**digits
        neg = value.negative?
        a = value.abs
        if overflow.zero?
          raise B.range_error('桁があふれます', error_code: ErrorCodes::DIGITS_OVERFLOW) if a >= lim || (neg && !signed)

          return [a, neg]
        end
        a %= lim
        neg = false unless signed
        neg = false if a.zero?
        [a, neg]
      end

      # バイト列の 16 進（小文字）
      def hex_of(data)
        data.unpack1('H*')
      end
    end
  end
end
