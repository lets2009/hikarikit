"""日割り（関数 id ``dates.terms.prorate``・``dates.terms.prorate_business``）。"""

from ..bizcore import invalid, range_error, round_div
from ..dates_calc._core import dim, from_ord, ord_of, to_ord
from ..dates_calc import error_codes as cec
from . import error_codes as ec
from ._util import need_enum, parse_calendar, is_business_day
from . import error_codes as ek
from ..com_error_detail import look

#: 日割りの金額の上限
AMOUNT_MAX = 10 ** 12


def _prorate_args(amount, a, b):
    if amount < 0:
        raise invalid(message="金額が負です", code=ec.NEGATIVE_AMOUNT)
    if amount > AMOUNT_MAX:
        raise range_error("金額は 10^12 までです", ec.AMOUNT_TOO_LARGE)
    if a > b:
        raise invalid(message="開始が終了より後です", code=cec.END_BEFORE_START)
    ya, ma, da = from_ord(a)
    yb, mb, db = from_ord(b)
    if (ya, ma) != (yb, mb):
        raise invalid(message="開始と終了は同じ月です", code=ec.NOT_SAME_MONTH)
    return ya, ma, da, db


class Prorate:
    """日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。"""

    @staticmethod
    @look(ek.LOOK_TERMS_PRORATE)
    def prorate(amount, from_date, to_date, basis, mode):
        """月額 amount を from_date〜to_date の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
        月の初日から末日までなら amount そのまま。"""
        need_enum(basis, (0, 1))
        need_enum(mode, (0, 1, 2, 3))
        a, b = ord_of(from_date), ord_of(to_date)
        y, m, da, db = _prorate_args(amount, a, b)
        dm = dim(y, m)
        if da == 1 and db == dm:
            return amount
        days = b - a + 1
        if basis == 0:
            return round_div(amount * days, dm, mode)
        return round_div(amount * min(days, 30), 30, mode)

    @staticmethod
    @look(ek.LOOK_TERMS_PRORATE_BUSINESS)
    def prorate_business(amount, from_date, to_date, calendar, mode):
        """月額 amount を営業日の数で日割りする（その月の営業日のうち from_date〜to_date にある日数 ÷ その月の営業日数）。"""
        need_enum(mode, (0, 1, 2, 3))
        a, b = ord_of(from_date), ord_of(to_date)
        y, m, da, db = _prorate_args(amount, a, b)
        cal = parse_calendar(calendar)
        first = to_ord(y, m, 1)
        last = to_ord(y, m, dim(y, m))
        den = sum(1 for n in range(first, last + 1) if is_business_day(cal, n))
        if den == 0:
            raise invalid(message="その月に営業日がありません", code=ec.NO_BUSINESS_DAY_IN_MONTH)
        num = sum(1 for n in range(a, b + 1) if is_business_day(cal, n))
        return round_div(amount * num, den, mode)
