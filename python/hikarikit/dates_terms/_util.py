"""締め・支払い・契約の内部の部品。日付は 0001-01-01 を 1 とする通日（整数）で計算する。"""

from ..bizcore import fullwidth_ascii_to_half, invalid, parse_error
from ..dates_calc._core import MAX_ORD, MIN_ORD, chk, dim, from_ord, to_ord, ym_add
from ..dates_calendar.company_calendar import _is_bd, _step, parse_calendar
from .. import com_error_codes as com
from . import error_codes as ec

#: 一覧の要素の上限
LIST_LIMIT = 3700
#: 月の一覧の上限（100 年）
MONTH_LIMIT = 1200
#: 更新の回数の上限
RENEW_LIMIT = 10000
#: 期間の上限（1,000 年）
TERM_MONTHS_MAX = 12000
TERM_DAYS_MAX = 3660000
SITE_DAYS_MAX = 3650
SITE_MONTHS_MAX = 120

_WS = " \t\r\n"

__all__ = ["MAX_ORD", "MIN_ORD", "chk", "dim", "from_ord", "to_ord", "ym_add", "parse_calendar"]


def squash(text):
    """全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。"""
    return "".join(c for c in fullwidth_ascii_to_half(text) if c not in _WS)


def digits_at(s, i, maxlen):
    """s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは !PARSE"""
    j = i
    while j < len(s) and "0" <= s[j] <= "9":
        j += 1
    if j == i or j - i > maxlen:
        raise parse_error(code=ec.UNREADABLE)
    return int(s[i:j]), j


def close_of(y, m, c):
    """y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日"""
    dm = dim(y, m)
    return to_ord(y, m, dm if (c == 0 or c >= dm) else c)


def closing_ord(n, c):
    """n 日を含む締めの期間の締め日（通日）"""
    y, m, _ = from_ord(n)
    e = close_of(y, m, c)
    if n <= e:
        return e
    y2, m2 = ym_add(y, m, 1)
    return close_of(y2, m2, c)


def need_enum(value, allowed):
    """列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）"""
    if value not in allowed:
        raise invalid(message="番号が不正です", code=com.BAD_ENUM)


def adjust_day(cal, n, mode):
    """休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
    3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。"""
    if mode == 0 or _is_bd(cal, n):
        return n
    if mode == 1:
        return _step(cal, n, 1)
    if mode == 2:
        return _step(cal, n, -1)
    ym = from_ord(n)[:2]
    if mode == 3:
        f = _step(cal, n, 1)
        return f if from_ord(f)[:2] == ym else _step(cal, n, -1)
    p = _step(cal, n, -1)
    return p if from_ord(p)[:2] == ym else _step(cal, n, 1)


def is_business_day(cal, n):
    return _is_bd(cal, n)
