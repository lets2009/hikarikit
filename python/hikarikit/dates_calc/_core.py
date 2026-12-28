"""日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用。

日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・言語の日付ライブラリには頼らない）。
公開の関数は ``datetime.date`` で受け渡し、境目（``to_ord``・``to_date_value``）だけで通日と変換する。
エラーは日付モジュールと同じ :class:`HikariKitDateError`（kind が RANGE / INVALID / PARSE）。
"""

import datetime

from ..dates._util import to_date
from .. import com_error_codes as com
from ..dates import error_codes as dec
from ..dates.errors import DateErrorKind, HikariKitDateError
from . import error_codes as ec

#: 一覧の要素・営業日を探す日数の上限
LIST_LIMIT = 3700
#: 祝日の範囲（年）
HOL_MIN, HOL_MAX = 1955, 2099
#: 和暦の範囲（年）
WAREKI_MIN_YEAR, WAREKI_MAX_YEAR = 1873, 2099

MIN_ORD = 1
#: 9999-12-31
MAX_ORD = 3652059
_CUM = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)


def range_error(message="日付が範囲外です", code=dec.DATE_OUT_OF_RANGE):
    return HikariKitDateError(DateErrorKind.RANGE, message, code)


def invalid(message="不正な値です", code=None):
    return HikariKitDateError(DateErrorKind.INVALID, message, code)


def parse_error(message="読み取れません", code=None):
    return HikariKitDateError(DateErrorKind.PARSE, message, code)


def is_leap(y):
    return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


def dim(y, m):
    if m == 2:
        return 29 if is_leap(y) else 28
    return 30 if m in (4, 6, 9, 11) else 31


def to_ord(y, m, d):
    """年月日 → 通日（0001-01-01 = 1）"""
    y1 = y - 1
    return y1 * 365 + y1 // 4 - y1 // 100 + y1 // 400 + _CUM[m - 1] + (1 if m > 2 and is_leap(y) else 0) + d


def from_ord(n):
    """通日 → (年, 月, 日)"""
    n0 = n - 1
    q400, r = divmod(n0, 146097)
    q100 = min(r // 36524, 3)
    r -= q100 * 36524
    q4, r = divmod(r, 1461)
    q1 = min(r // 365, 3)
    r -= q1 * 365
    y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1
    m = 1
    while r >= dim(y, m):
        r -= dim(y, m)
        m += 1
    return y, m, r + 1


def iso_wd(n):
    """ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜"""
    return (n - 1) % 7 + 1


def chk(n):
    """通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE）"""
    if n < MIN_ORD or n > MAX_ORD:
        raise range_error()
    return n


def ord_of(value, name="date"):
    """``datetime.date``（``datetime`` は日付部分だけ）→ 通日"""
    d = to_date(value, name)
    return to_ord(d.year, d.month, d.day)


def date_of(n):
    """通日 → ``datetime.date``（範囲外は RANGE）"""
    chk(n)
    y, m, d = from_ord(n)
    return datetime.date(y, m, d)


def fmt_date(n):
    y, m, d = from_ord(n)
    return "%04d-%02d-%02d" % (y, m, d)


def isdig(s):
    return len(s) > 0 and all("0" <= c <= "9" for c in s)


def parse_iso(s):
    """``YYYY-MM-DD``（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。"""
    if len(s) != 10 or s[4] != "-" or s[7] != "-" or not isdig(s[:4]) or not isdig(s[5:7]) or not isdig(s[8:]):
        raise invalid("YYYY-MM-DD の形ではありません", ec.DATE_FORMAT)
    y, m, d = int(s[:4]), int(s[5:7]), int(s[8:])
    if y < 1 or m < 1 or m > 12 or d < 1 or d > dim(y, m):
        raise invalid("存在しない日付です", com.NO_SUCH_DATE)
    return to_ord(y, m, d)


def parse_ym(s):
    """``YYYY-MM`` → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。"""
    if len(s) != 7 or s[4] != "-" or not isdig(s[:4]) or not isdig(s[5:]):
        raise invalid("YYYY-MM の形ではありません", ec.YEAR_MONTH_FORMAT)
    y, m = int(s[:4]), int(s[5:])
    if m < 1 or m > 12:
        raise invalid("月は 1〜12 です", ec.BAD_MONTH)
    if y < 1:
        raise range_error()
    return y, m


def fmt_ym(y, m):
    return "%04d-%02d" % (y, m)


def ym_add(y, m, k):
    t = y * 12 + (m - 1) + k
    y2, m2 = t // 12, t % 12 + 1
    if y2 < 1 or y2 > 9999:
        raise range_error()
    return y2, m2


def need_year(y):
    if y < 1 or y > 9999:
        raise range_error("年は 1〜9999 です", dec.YEAR_OUT_OF_RANGE)


def need_month(m):
    if m < 1 or m > 12:
        raise invalid("月は 1〜12 です", ec.BAD_MONTH)


# ---- 曜日の名前
WD_KANJI = "月火水木金土日"
WD_EN3 = ("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
WD_EN = ("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")

# ---- 元号（名前, 略記の英字, 1 文字, 初日, 末日 または None）
ERAS = (
    ("明治", "M", "明", to_ord(1868, 1, 25), to_ord(1912, 7, 29)),
    ("大正", "T", "大", to_ord(1912, 7, 30), to_ord(1926, 12, 24)),
    ("昭和", "S", "昭", to_ord(1926, 12, 25), to_ord(1989, 1, 7)),
    ("平成", "H", "平", to_ord(1989, 1, 8), to_ord(2019, 4, 30)),
    ("令和", "R", "令", to_ord(2019, 5, 1), None),
)
WAREKI_MIN_ORD = to_ord(WAREKI_MIN_YEAR, 1, 1)
WAREKI_MAX_ORD = to_ord(WAREKI_MAX_YEAR, 12, 31)


def era_of_ord(n):
    """通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE）"""
    if n < WAREKI_MIN_ORD or n > WAREKI_MAX_ORD:
        raise range_error("和暦は 1873-01-01〜2099-12-31 だけです", dec.WAREKI_OUT_OF_RANGE)
    for e in reversed(ERAS):
        if n >= e[3]:
            return e
    raise AssertionError("到達しない")


def era_parts(n):
    """(元号の行, 元号の年)"""
    e = era_of_ord(n)
    return e, from_ord(n)[0] - from_ord(e[3])[0] + 1


# ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
_hol_cache: dict = {}


def holiday_name(n):
    """祝日の名前。祝日でなければ None。1955〜2099 年の外は RANGE。"""
    if n not in _hol_cache:
        from ..dates.holidays import Holidays
        y, m, d = from_ord(n)
        if y < HOL_MIN or y > HOL_MAX:
            raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)
        if len(_hol_cache) > 20000:
            _hol_cache.clear()
        _hol_cache[n] = Holidays.name_of(datetime.date(y, m, d))
    return _hol_cache[n]
