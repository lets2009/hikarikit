# frozen_string_literal: true

module HikariKit
  module Allocate
    # 単価×数量・掛け率・値引き・利益率と値入率・原価から売価。金額は整数（円）
    module Price
      module_function

      # 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE
      def line_total(unit_price, quantity, rounding)
        Util.check_enum(rounding, 4)
        p, sp = Util.parse_dec(unit_price)
        q, sq = Util.parse_dec(quantity)
        Util.amount_ok(B.round_div(p * q, 10**(sp + sq), rounding))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_LINE_TOTAL, [unit_price, quantity, rounding])
        raise
      end

      # 金額 × 掛け率（%の小数。7 掛けは 70）。rate は 0 以上（100 を超えてよい）、負は !INVALID
      def apply_rate(amount, rate, rounding)
        Util.check_enum(rounding, 4)
        B.check_long_arg(amount)
        r, s = Util.parse_dec(rate)
        raise B.invalid(nil, '掛け率が負です', error_code: ErrorCodes::NEGATIVE_VALUE) if r.negative?

        Util.amount_ok(amount)
        Util.amount_ok(B.round_div(amount * r, 100 * (10**s), rounding))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_APPLY_RATE, [amount, rate, rounding])
        raise
      end

      # 値引き後の金額。kind 0 率（0〜100）・kind 1 額（整数で 0〜金額）
      def discount(amount, kind, value, rounding)
        Util.check_enum(kind, 2)
        Util.check_enum(rounding, 4)
        B.check_long_arg(amount)
        v, s = Util.parse_dec(value)
        raise B.invalid(nil, '金額・値が負です', error_code: ErrorCodes::NEGATIVE_VALUE) if amount.negative? || v.negative?

        if kind.zero?
          raise B.invalid(nil, '率が 100 を超えています', error_code: ErrorCodes::DISCOUNT_RATE_OVER_100) if v > 100 * (10**s)

          d = nil
        else
          raise B.invalid(nil, '値引きの額が不正です', error_code: ErrorCodes::DISCOUNT_AMOUNT_INVALID) if s != 0 || v > amount

          d = v
        end
        Util.amount_ok(amount)
        d = B.round_div(amount * v, 100 * (10**s), rounding) if d.nil?
        amount - d
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_DISCOUNT, [amount, kind, value, rounding])
        raise
      end

      # 利益率（%）→ 値入率（%）。利益率 100 以上は !INVALID（負は可）。結果は小数点以下 scale 桁（0〜9）の文字列
      def margin_to_markup(margin, scale, rounding)
        Util.check_enum(rounding, 4)
        m, s = Util.parse_dec(margin)
        raise B.invalid(nil, '桁数・利益率が不正です', error_code: ErrorCodes::MARGIN_INVALID) if scale.negative? || scale > 9 || m >= 100 * (10**s)

        Util.fmt_dec_checked(B.round_div(100 * m * (10**scale), 100 * (10**s) - m, rounding), scale)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_MARGIN_TO_MARKUP, [margin, scale, rounding])
        raise
      end

      # 値入率（%）→ 利益率（%）。値入率が −100 以下は !INVALID
      def markup_to_margin(markup, scale, rounding)
        Util.check_enum(rounding, 4)
        u, s = Util.parse_dec(markup)
        raise B.invalid(nil, '桁数・値入率が不正です', error_code: ErrorCodes::MARKUP_INVALID) if scale.negative? || scale > 9 || 100 * (10**s) + u <= 0

        Util.fmt_dec_checked(B.round_div(100 * u * (10**scale), 100 * (10**s) + u, rounding), scale)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_MARKUP_TO_MARGIN, [markup, scale, rounding])
        raise
      end

      # 原価 → 売価。kind 0 利益率・kind 1 値入率
      def price_from_cost(cost, kind, percent, rounding)
        Util.check_enum(kind, 2)
        Util.check_enum(rounding, 4)
        B.check_long_arg(cost)
        p, s = Util.parse_dec(percent)
        one = 100 * (10**s)
        raise B.invalid(nil, '原価が負です', error_code: ErrorCodes::NEGATIVE_VALUE) if cost.negative?
        raise B.invalid(nil, '利益率が 100 以上です', error_code: ErrorCodes::MARGIN_INVALID) if kind.zero? && p >= one
        raise B.invalid(nil, '値入率が −100 以下です', error_code: ErrorCodes::MARKUP_INVALID) if kind == 1 && one + p <= 0

        Util.amount_ok(cost)
        v = kind.zero? ? B.round_div(cost * one, one - p, rounding) : B.round_div(cost * (one + p), one, rounding)
        Util.amount_ok(v)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PRICE_PRICE_FROM_COST, [cost, kind, percent, rounding])
        raise
      end
    end
  end
end
