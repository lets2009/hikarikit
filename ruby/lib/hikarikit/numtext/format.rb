# frozen_string_literal: true

module HikariKit
  module Numtext
    # 固定小数・負の金額・万億の形・単位の書き出しと換算
    module Format
      UNIT_FACTOR = [1, 10**3, 10**4, 10**6, 10**7, 10**8].freeze

      module_function

      # 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。with_comma なら整数部を 3 桁区切り
      def fixed(value, scale, with_comma)
        B.check_long_arg(value)
        raise B.invalid(nil, '小数点以下の桁数が 0〜18 の外です', error_code: ErrorCodes::SCALE_OUT_OF_RANGE) if scale.negative? || scale > 18

        neg = value.negative?
        s = value.abs.to_s.rjust(scale + 1, '0')
        if scale.positive?
          ip = s[0...-scale]
          fp = s[-scale..]
        else
          ip = s
          fp = ''
        end
        ip = Util.commas(ip.to_i) if with_comma
        (neg ? '-' : '') + ip + (scale.positive? ? ".#{fp}" : '')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_FIXED, [value, scale, with_comma])
        raise
      end

      # 負の金額の書き方（3 桁区切りつき）。style: 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)。0 以上は符号なし
      def negative(amount, style)
        Util.check_enum(style, 4)
        B.check_long_arg(amount)
        s = Util.commas(amount.abs)
        return s if amount >= 0

        ["-#{s}", "▲#{s}", "△#{s}", "(#{s})"][style]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_NEGATIVE, [amount, style])
        raise
      end

      # 3億5,000万 の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）
      def man_oku(amount, style)
        Util.check_enum(style, 2)
        B.check_long_arg(amount)
        a = amount.abs
        raise B.range_error('範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if a >= Kanji::KANJI_VALUE_LIMIT

        parts = [[a / 10**12, '兆'], [a / 10**8 % 10**4, '億'], [a / 10**4 % 10**4, '万'], [a % 10**4, '']]
        s = parts.reject { |v, _| v.zero? }.map { |v, u| Util.commas(v) + u }.join
        s = '0' if s.empty?
        s += '円' if style == 1
        (amount.negative? ? '-' : '') + s
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_MAN_OKU, [amount, style])
        raise
      end

      # 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）
      def to_unit(amount, unit, scale, rounding)
        Util.check_enum(unit, 6)
        Util.check_mode(rounding)
        B.check_long_arg(amount)
        raise B.invalid(nil, '小数点以下の桁数が 0〜9 の外です', error_code: HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if scale.negative? || scale > 9
        raise B.range_error('金額が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if amount.abs >= AMOUNT_LIMIT

        v = B.round_div(amount * (10**scale), UNIT_FACTOR[unit], rounding)
        raise B.range_error('結果が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if v.abs >= FIXED_LIMIT

        v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_TO_UNIT, [amount, unit, scale, rounding])
        raise
      end

      # 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。to_unit の逆
      def from_unit(value, scale, unit, rounding)
        Util.check_enum(unit, 6)
        Util.check_mode(rounding)
        B.check_long_arg(value)
        raise B.invalid(nil, '小数点以下の桁数が 0〜9 の外です', error_code: HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if scale.negative? || scale > 9
        raise B.range_error('値が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if value.abs >= FIXED_LIMIT

        v = B.round_div(value * UNIT_FACTOR[unit], 10**scale, rounding)
        raise B.range_error('結果が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if v.abs >= AMOUNT_LIMIT

        v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_FROM_UNIT, [value, scale, unit, rounding])
        raise
      end
    end
  end
end
