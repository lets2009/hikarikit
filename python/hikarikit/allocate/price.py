"""単価×数量・掛け率・値引き・利益率と値入率・原価から売価（allocate.price）。

小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE。形の誤りは !INVALID）。端数処理は一度だけ（結果を分数にしてから丸める）。
途中の積は 64 ビットを超えるが、答えだけを見る（docs/allocate-design.md の 6）。
"""

from hikarikit.bizcore import check_long_arg, invalid, round_div

from . import error_codes as ec

from ._dec import amount_ok, check_enum, fmt_dec_checked, parse_dec
from . import error_codes as ek
from ..com_error_detail import look


class Price(object):
    """単価・掛け率・値引き・利益率・値入率。金額は整数（円）。"""

    @staticmethod
    @look(ek.LOOK_PRICE_LINE_TOTAL)
    def line_total(unit_price, quantity, rounding):
        """単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
        rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。"""
        check_enum(rounding, 4)
        p, sp = parse_dec(unit_price)
        q, sq = parse_dec(quantity)
        return amount_ok(round_div(p * q, 10 ** (sp + sq), rounding))

    @staticmethod
    @look(ek.LOOK_PRICE_APPLY_RATE)
    def apply_rate(amount, rate, rounding):
        """金額 × 掛け率（%の小数。7 掛けは ``70``）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満。"""
        check_enum(rounding, 4)
        check_long_arg(amount)
        r, s = parse_dec(rate)
        if r < 0:
            raise invalid(message="掛け率が負です", code=ec.NEGATIVE_VALUE)
        amount_ok(amount)
        return amount_ok(round_div(amount * r, 100 * 10 ** s, rounding))

    @staticmethod
    @look(ek.LOOK_PRICE_DISCOUNT)
    def discount(amount, kind, value, rounding):
        """値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
        kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID。"""
        check_enum(kind, 2)
        check_enum(rounding, 4)
        check_long_arg(amount)
        v, s = parse_dec(value)
        if amount < 0 or v < 0:
            raise invalid(message="金額・値が負です", code=ec.NEGATIVE_VALUE)
        if kind == 0:
            if v > 100 * 10 ** s:
                raise invalid(message="率が 100 を超えています", code=ec.DISCOUNT_RATE_OVER_100)
            d = None
        else:
            if s != 0 or v > amount:
                raise invalid(message="値引きの額が不正です", code=ec.DISCOUNT_AMOUNT_INVALID)
            d = v
        amount_ok(amount)
        if d is None:
            d = round_div(amount * v, 100 * 10 ** s, rounding)
        return amount - d

    @staticmethod
    @look(ek.LOOK_PRICE_MARGIN_TO_MARKUP)
    def margin_to_markup(margin, scale, rounding):
        """利益率（%）→ 値入率（%）。``値入率 = 利益率 ÷ (100 − 利益率) × 100``。利益率 100 以上は !INVALID（負は可）。
        結果は小数点以下 scale 桁（0〜9）の文字列。"""
        check_enum(rounding, 4)
        m, s = parse_dec(margin)
        if scale < 0 or scale > 9 or m >= 100 * 10 ** s:
            raise invalid(message="桁数・利益率が不正です", code=ec.MARGIN_INVALID)
        return fmt_dec_checked(round_div(100 * m * 10 ** scale, 100 * 10 ** s - m, rounding), scale)

    @staticmethod
    @look(ek.LOOK_PRICE_MARKUP_TO_MARGIN)
    def markup_to_margin(markup, scale, rounding):
        """値入率（%）→ 利益率（%）。``利益率 = 値入率 ÷ (100 + 値入率) × 100``。値入率が −100 以下は !INVALID。"""
        check_enum(rounding, 4)
        u, s = parse_dec(markup)
        if scale < 0 or scale > 9 or 100 * 10 ** s + u <= 0:
            raise invalid(message="桁数・値入率が不正です", code=ec.MARKUP_INVALID)
        return fmt_dec_checked(round_div(100 * u * 10 ** scale, 100 * 10 ** s + u, rounding), scale)

    @staticmethod
    @look(ek.LOOK_PRICE_PRICE_FROM_COST)
    def price_from_cost(cost, kind, percent, rounding):
        """原価 → 売価。kind 0 利益率: ``売価 = 原価 ÷ (1 − 率)``（率 100 以上は !INVALID）。
        kind 1 値入率: ``売価 = 原価 × (1 + 率)``（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満。"""
        check_enum(kind, 2)
        check_enum(rounding, 4)
        check_long_arg(cost)
        p, s = parse_dec(percent)
        one = 100 * 10 ** s
        if cost < 0:
            raise invalid(message="原価が負です", code=ec.NEGATIVE_VALUE)
        if kind == 0 and p >= one:
            raise invalid(message="利益率が 100 以上です", code=ec.MARGIN_INVALID)
        if kind == 1 and one + p <= 0:
            raise invalid(message="値入率が −100 以下です", code=ec.MARKUP_INVALID)
        amount_ok(cost)
        if kind == 0:
            v = round_div(cost * one, one - p, rounding)
        else:
            v = round_div(cost * (one + p), one, rounding)
        return amount_ok(v)
