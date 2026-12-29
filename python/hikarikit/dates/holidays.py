"""日本の祝日・休日。

対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。

名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
"""

import datetime

from ._util import to_date
from . import error_codes as ec
from .errors import DateErrorKind, HikariKitDateError
from . import error_codes as ek
from ..com_error_detail import look

_FURIKAE_START = datetime.date(1973, 4, 12)
_KOKUMIN_START = datetime.date(1985, 12, 27)
_LAW_2007 = datetime.date(2007, 1, 1)
_ONE_DAY = datetime.timedelta(days=1)

_SUNDAY = 6


def _tdiv(a, b):
    """0 方向への切り捨ての整数除算（Java の / と同じ）。"""
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q


def _nth_monday(y, m, n):
    first = datetime.date(y, m, 1)
    return 1 + (0 - first.weekday()) % 7 + 7 * (n - 1)


class Holidays:
    """日本の祝日・休日。"""

    MIN_YEAR = 1955
    MAX_YEAR = 2099

    @staticmethod
    @look(ek.LOOK_HOLIDAYS_NAME_OF)
    def name_of(date):
        """祝日・休日の名称。祝日でなければ None。範囲外は RANGE。"""
        date = to_date(date)
        _check_range(date)
        name = _national(date)
        if name is not None:
            return name
        # 振替休日
        if date >= _LAW_2007 + _ONE_DAY:
            k = date - _ONE_DAY
            while _national(k) is not None:
                if k.weekday() == _SUNDAY and k >= _LAW_2007:
                    return "休日"
                k -= _ONE_DAY
        prev = date - _ONE_DAY
        if (prev >= _FURIKAE_START and prev < _LAW_2007
                and prev.weekday() == _SUNDAY and _national(prev) is not None):
            return "休日"
        # 国民の休日
        if date >= _KOKUMIN_START and _national(prev) is not None and _national(date + _ONE_DAY) is not None:
            if date >= _LAW_2007 or date.weekday() != _SUNDAY:
                return "休日"
        return None

    @staticmethod
    @look(ek.LOOK_HOLIDAYS_IS_HOLIDAY)
    def is_holiday(date):
        """祝日・休日なら True。範囲外は RANGE。"""
        return Holidays.name_of(date) is not None


def _check_range(date):
    if date.year < Holidays.MIN_YEAR or date.year > Holidays.MAX_YEAR:
        raise HikariKitDateError(
            DateErrorKind.RANGE,
            "祝日は %d〜%d 年だけ扱えます" % (Holidays.MIN_YEAR, Holidays.MAX_YEAR),
            ec.HOLIDAY_YEAR_OUT_OF_RANGE)


def _vernal_equinox(y):
    """春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。"""
    if y <= 1979:
        v = 208357 * 100 + 242194 * (y - 1980) - _tdiv(y - 1983, 4) * 1000000
    else:
        v = 208431 * 100 + 242194 * (y - 1980) - _tdiv(y - 1980, 4) * 1000000
    return v // 1000000


def _autumnal_equinox(y):
    """秋分日。"""
    if y <= 1979:
        v = 232588 * 100 + 242194 * (y - 1980) - _tdiv(y - 1983, 4) * 1000000
    else:
        v = 232488 * 100 + 242194 * (y - 1980) - _tdiv(y - 1980, 4) * 1000000
    return v // 1000000


def _national(date):
    """国民の祝日（振替休日・国民の休日を除く）。範囲外の年は None。"""
    y = date.year
    d = date.day
    mo = date.month
    if mo == 1:
        if d == 1:
            return "元日"
        if (d == 15) if y <= 1999 else (d == _nth_monday(y, 1, 2)):
            return "成人の日"
    elif mo == 2:
        if d == 11 and y >= 1967:
            return "建国記念の日"
        if d == 23 and y >= 2020:
            return "天皇誕生日"
        if y == 1989 and d == 24:
            return "大喪の礼"
    elif mo == 3:
        if d == _vernal_equinox(y):
            return "春分の日"
    elif mo == 4:
        if d == 29:
            return "天皇誕生日" if y <= 1988 else ("みどりの日" if y <= 2006 else "昭和の日")
        if y == 1959 and d == 10:
            return "結婚の儀"
    elif mo == 5:
        if d == 3:
            return "憲法記念日"
        if d == 4 and y >= 2007:
            return "みどりの日"
        if d == 5:
            return "こどもの日"
        if y == 2019 and d == 1:
            return "休日（祝日扱い）"
    elif mo == 6:
        if y == 1993 and d == 9:
            return "結婚の儀"
    elif mo == 7:
        if y == 2020:
            return "海の日" if d == 23 else ("スポーツの日" if d == 24 else None)
        if y == 2021:
            return "海の日" if d == 22 else ("スポーツの日" if d == 23 else None)
        if 1996 <= y <= 2002 and d == 20:
            return "海の日"
        if y >= 2003 and d == _nth_monday(y, 7, 3):
            return "海の日"
    elif mo == 8:
        if y == 2020:
            return "山の日" if d == 10 else None
        if y == 2021:
            return "山の日" if d == 8 else None
        if y >= 2016 and d == 11:
            return "山の日"
    elif mo == 9:
        if d == _autumnal_equinox(y):
            return "秋分の日"
        if 1966 <= y <= 2002 and d == 15:
            return "敬老の日"
        if y >= 2003 and d == _nth_monday(y, 9, 3):
            return "敬老の日"
    elif mo == 10:
        if y == 2020 or y == 2021:
            return None  # 五輪の年は 7 月へ移動
        if 1966 <= y <= 1999 and d == 10:
            return "体育の日"
        if y >= 2000 and d == _nth_monday(y, 10, 2):
            if y <= 2018:
                return "体育の日"
            return "体育の日（スポーツの日）" if y == 2019 else "スポーツの日"
        if y == 2019 and d == 22:
            return "休日（祝日扱い）"
    elif mo == 11:
        if d == 3:
            return "文化の日"
        if d == 23:
            return "勤労感謝の日"
        if y == 1990 and d == 12:
            return "即位礼正殿の儀"
    else:
        if d == 23 and 1989 <= y <= 2018:
            return "天皇誕生日"
    return None
