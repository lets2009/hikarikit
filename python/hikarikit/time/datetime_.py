"""日時（``YYYY-MM-DD HH:MM``）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。"""

from ..bizcore import invalid, range_error
from ..dates_calc._core import MAX_ORD, MIN_ORD, fmt_date, parse_iso
from . import error_codes as ec
from ._text import digits
from . import error_codes as ek
from ..com_error_detail import look

#: time.datetime.add_minutes の分の絶対値の上限（超えたら !RANGE）
ADD_LIMIT = 10 ** 10


def _parse_dt(s):
    """``YYYY-MM-DD HH:MM``（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID。"""
    if len(s) != 16 or s[10] != " " or s[13] != ":" or not digits(s[11:13]) or not digits(s[14:]):
        raise invalid(message="YYYY-MM-DD HH:MM の形ではありません", code=ec.DATETIME_FORMAT)
    n = parse_iso(s[:10])
    h, m = int(s[11:13]), int(s[14:])
    if h > 23 or m > 59:
        raise invalid(message="時刻が不正です", code=ec.BAD_DATETIME_TIME)
    return n * 1440 + h * 60 + m


class DateTime:
    """日時の足し引き（関数 id ``time.datetime.*``）。日時は ``YYYY-MM-DD HH:MM`` の文字列。"""

    @staticmethod
    @look(ek.LOOK_DATETIME_ADD_MINUTES)
    def add_minutes(datetime_text, minutes):
        """日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE。"""
        t = _parse_dt(datetime_text)
        if abs(minutes) > ADD_LIMIT:
            raise range_error("分が大きすぎます", ec.ADD_MINUTES_TOO_LARGE)
        t += minutes
        n, hm = t // 1440, t % 1440
        if n < MIN_ORD or n > MAX_ORD:
            raise range_error("日時が範囲の外です", ec.DATETIME_OUT_OF_RANGE)
        return "%s %02d:%02d" % (fmt_date(n), hm // 60, hm % 60)

    @staticmethod
    @look(ek.LOOK_DATETIME_DIFF_MINUTES)
    def diff_minutes(from_datetime, to_datetime):
        """2 つの日時の間の分（終了 − 開始。終了が前なら負）。"""
        a = _parse_dt(from_datetime)
        b = _parse_dt(to_datetime)
        return b - a
