"""加重平均の単価・在庫単価（移動平均法・総平均法）（allocate.average）。

根拠: 法人税法施行令 第 28 条（総平均法・移動平均法）。単価の端数処理を決めた条文は無く、引数で受ける。
数量は小数点以下 3 桁まで（内部は 1000 倍の整数）。
"""

from hikarikit.bizcore import format_decimal, invalid, range_error, round_div

from . import error_codes as ec

from ._dec import (AMOUNT_LIMIT, FIXED_LIMIT, check_enum, fmt_dec_checked, need_items, parse_dec, parse_dec_list)
from . import error_codes as ek
from ..com_error_detail import look

QTY_SCALE = 3          # 在庫の数量は小数点以下 3 桁まで


def _qty(cell):
    q, s = parse_dec(cell)
    if s > QTY_SCALE:
        raise invalid(message="数量は小数点以下 3 桁までです", code=ec.QTY_TOO_MANY_DECIMALS)
    q *= 10 ** (QTY_SCALE - s)
    if q < 0:
        raise invalid(message="数量が負です", code=ec.NEGATIVE_VALUE)
    return q


def _amt(cell):
    a, s = parse_dec(cell)
    if s != 0 or a < 0:
        raise invalid(message="金額は 0 以上の整数です", code=ec.AMOUNT_NOT_NONNEG_INTEGER)
    return a


def _rows(rows, only_in):
    """表の行 → [(種類, 数量×1000, 金額)]。形の誤りは !INVALID。"""
    if not rows:
        raise invalid(message="表が空です", code=ec.TABLE_EMPTY)
    out = []
    for r in rows:
        if len(r) == 3 and r[0] == "I":
            q, a = _qty(r[1]), _amt(r[2])
            if q <= 0:
                raise invalid(message="数量が 0 以下です", code=ec.QTY_NOT_POSITIVE)
            out.append(("I", q, a))
        elif len(r) == 2 and r[0] == "O" and not only_in:
            q = _qty(r[1])
            if q <= 0:
                raise invalid(message="数量が 0 以下です", code=ec.QTY_NOT_POSITIVE)
            out.append(("O", q, 0))
        else:
            raise invalid(message="受払の行の形が不正です", code=ec.BAD_LEDGER_ROW)
    return out


def _price(a, q, ps, mode):
    return round_div(a * 10 ** (ps + QTY_SCALE), q, mode) if q > 0 else 0


def _pay(q_out, q_all, a_all, price, ps, mode):
    if q_out == q_all:
        return a_all
    return min(a_all, round_div(q_out * price, 10 ** (ps + QTY_SCALE), mode))


class Average(object):
    """加重平均・移動平均法・総平均法。"""

    @staticmethod
    @look(ek.LOOK_AVERAGE_WEIGHTED)
    def weighted(prices, quantities, scale, rounding):
        """``Σ(単価×数量) ÷ Σ数量``。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
        件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）。
        途中の最大は約 10^45（150 ビット）。"""
        check_enum(rounding, 4)
        pr = parse_dec_list(prices, 12, 6)
        qs = parse_dec_list(quantities, 12, 6)
        if not pr or len(pr) != len(qs) or scale < 0 or scale > 6:
            raise invalid(message="件数・桁数が不正です", code=ec.WEIGHTED_ARGS_INVALID)
        if any(p < 0 for p, _ in pr) or any(q < 0 for q, _ in qs):
            raise invalid(message="負の単価・数量です", code=ec.NEGATIVE_VALUE)
        sp = max(s for _, s in pr)
        sq = max(s for _, s in qs)
        P = [p * 10 ** (sp - s) for p, s in pr]
        Q = [q * 10 ** (sq - s) for q, s in qs]
        if sum(Q) == 0:
            raise invalid(message="数量の合計が 0 です", code=ec.QTY_TOTAL_ZERO)
        num = sum(p * q for p, q in zip(P, Q))
        return fmt_dec_checked(round_div(num * 10 ** scale, sum(Q) * 10 ** sp, rounding), scale)

    @staticmethod
    @look(ek.LOOK_AVERAGE_MOVING)
    def moving(rows, price_scale, rounding):
        """移動平均法の在庫の推移。rows は ``["I", 数量, 受入金額]``（受入）と ``["O", 数量]``（払出）の表。
        結果の各行は ``[在庫数量, 在庫金額, 平均単価, 払出金額]``（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE。"""
        check_enum(rounding, 4)
        need_items(rows)
        ps = price_scale
        if ps < 0 or ps > 6:
            raise invalid(message="平均単価の桁数が不正です", code=ec.PRICE_SCALE_OUT_OF_RANGE)
        rs = _rows(rows, False)
        Q = A = price = 0
        out = []
        for kind, q, a in rs:
            pay = 0
            if kind == "I":
                Q += q
                A += a
                price = _price(A, Q, ps, rounding)
            else:
                if q > Q:
                    raise invalid(message="在庫より多い払出です", code=ec.ISSUE_MORE_THAN_STOCK)
                pay = _pay(q, Q, A, price, ps, rounding)
                Q -= q
                A -= pay
                if Q == 0:
                    price = 0
            if Q >= AMOUNT_LIMIT or A >= AMOUNT_LIMIT or price >= FIXED_LIMIT:
                raise range_error("在庫が範囲の外です", ec.STOCK_OUT_OF_RANGE)
            out.append([format_decimal(Q, QTY_SCALE), str(A), format_decimal(price, ps), str(pay)])
        return out

    @staticmethod
    @look(ek.LOOK_AVERAGE_TOTAL)
    def total(rows, issue_qty, price_scale, rounding):
        """総平均法。rows は ``["I", 数量, 金額]`` の表（期首の繰越も I）。結果は ``[平均単価, 払出金額, 期末数量, 期末金額]``（文字列）。"""
        check_enum(rounding, 4)
        need_items(rows)
        iq, isc = parse_dec(issue_qty)
        ps = price_scale
        if ps < 0 or ps > 6:
            raise invalid(message="平均単価の桁数が不正です", code=ec.PRICE_SCALE_OUT_OF_RANGE)
        rs = _rows(rows, True)
        if isc > QTY_SCALE or iq < 0:
            raise invalid(message="払出数量が不正です", code=ec.ISSUE_QTY_INVALID)
        iq *= 10 ** (QTY_SCALE - isc)
        Q = sum(q for _, q, _ in rs)
        A = sum(a for _, _, a in rs)
        if iq > Q:
            raise invalid(message="払出数量が在庫より多いです", code=ec.ISSUE_MORE_THAN_STOCK)
        if Q >= AMOUNT_LIMIT or A >= AMOUNT_LIMIT:
            raise range_error("在庫が範囲の外です", ec.STOCK_OUT_OF_RANGE)
        price = _price(A, Q, ps, rounding)
        pay = _pay(iq, Q, A, price, ps, rounding) if iq > 0 else 0
        return [fmt_dec_checked(price, ps), str(pay), format_decimal(Q - iq, QTY_SCALE), str(A - pay)]
