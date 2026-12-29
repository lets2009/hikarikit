"""内部用。日付の補助関数。"""

import datetime

from . import error_codes as ec
from .errors import DateErrorKind, HikariKitDateError


def is_leap_year(y):
    return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


def days_in_month(y, m):
    if m == 2:
        return 29 if is_leap_year(y) else 28
    if m in (4, 6, 9, 11):
        return 30
    return 31


def to_date(value, name="date"):
    """日付型（datetime.date）を受け取る。datetime は日付部分だけを使う（時刻・タイムゾーンは見ない）。"""
    if isinstance(value, datetime.datetime):
        return value.date()
    if isinstance(value, datetime.date):
        return value
    raise TypeError("%s は datetime.date で指定してください（%s が渡されました）" % (name, type(value).__name__))


def plus_days(d, n):
    """日数を足す。表せる範囲（年 1〜9999）を超えたら RANGE。"""
    try:
        return d + datetime.timedelta(days=n)
    except OverflowError:
        raise HikariKitDateError(DateErrorKind.RANGE, "日付が範囲外になりました", ec.DATE_OUT_OF_RANGE)
