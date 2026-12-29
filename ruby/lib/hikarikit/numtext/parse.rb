# frozen_string_literal: true

module HikariKit
  module Numtext
    # 数字のゆれを読む
    module Parse
      SMALL = { '千' => 3, '百' => 2, '十' => 1 }.freeze
      BIG = { '兆' => 3, '億' => 2, '万' => 1 }.freeze
      K = 10**RUN_FRAC_AMOUNT

      module_function

      # 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする
      def fixed(text, scale, rounding)
        Util.check_mode(rounding)
        raise B.invalid(nil, '小数点以下の桁数が 0〜9 の外です', error_code: HikariKit::Bizcore::ErrorCodes::BAD_DIGITS) if scale.negative? || scale > 9

        body, neg = Util.strip_wrappers(text)
        raise B.parse_error('数字として読めません', error_code: ErrorCodes::NOT_A_NUMBER) unless body.match?(NUM_FULL)

        flags = []
        u, f = Util.num_value(body, RUN_FRAC_FIXED, flags)
        raise B.range_error('桁数が多すぎます', error_code: ErrorCodes::TOO_MANY_DIGITS) unless flags.empty?

        v = B.round_div(u * (10**scale), 10**f, rounding)
        raise B.range_error('範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if v >= FIXED_LIMIT

        neg ? -v : v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PARSE_FIXED, [text, scale, rounding])
        raise
      end

      # 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする
      def amount(text, rounding)
        Util.check_mode(rounding)
        body, neg = Util.strip_wrappers(text)
        raise B.parse_error('数字がありません', error_code: ErrorCodes::NOT_A_NUMBER) if body.empty?

        flags = []
        chars = body.chars
        n = chars.length
        pos = 0
        last_big = 4
        total = 0
        num_at = lambda do |p|
          m = NUM_AT.match(body, p)
          return [nil, p] if m.nil?

          u, f = Util.num_value(m[0], RUN_FRAC_AMOUNT, flags)
          [u * (10**(RUN_FRAC_AMOUNT - f)), m.end(0)]
        end
        loop do
          sec = 0
          last_small = 4
          any_term = false
          loop do
            num, pos = num_at.call(pos)
            if pos < n && SMALL.key?(chars[pos])
              o = SMALL[chars[pos]]
              raise B.parse_error('単位の順序が不正です', error_code: ErrorCodes::BAD_UNIT_ORDER) if o >= last_small

              sec += (num.nil? ? K : num) * (10**o)
              last_small = o
              pos += 1
              any_term = true
              next
            end
            unless num.nil?
              sec += num
              any_term = true
            end
            break
          end
          raise B.parse_error('数字がありません', error_code: ErrorCodes::NOT_A_NUMBER) unless any_term

          if pos < n && BIG.key?(chars[pos])
            o = BIG[chars[pos]]
            raise B.parse_error('単位の順序が不正です', error_code: ErrorCodes::BAD_UNIT_ORDER) if o >= last_big

            total += sec * (10**(4 * o))
            last_big = o
            pos += 1
            break if pos == n

            next
          end
          total += sec
          raise B.parse_error('読めない文字があります', error_code: ErrorCodes::NOT_A_NUMBER) if pos != n

          break
        end
        raise B.range_error('桁数が多すぎます', error_code: ErrorCodes::TOO_MANY_DIGITS) unless flags.empty?

        v = B.round_div(total, K, rounding)
        raise B.range_error('範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if v >= AMOUNT_LIMIT

        neg ? -v : v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PARSE_AMOUNT, [text, rounding])
        raise
      end
    end
  end
end
