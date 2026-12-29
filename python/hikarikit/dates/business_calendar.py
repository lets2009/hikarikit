"""営業日のカレンダー。"""

import datetime

from ._util import days_in_month, plus_days, to_date
from .adjust import Adjust
from . import error_codes as ec
from .errors import DateErrorKind, HikariKitDateError
from .holidays import Holidays
from . import error_codes as ek
from ..com_error_detail import look

#: 休みが続きすぎる設定で止まらないための上限
_MAX_CONSECUTIVE_OFF = 366


class BusinessCalendar:
    """営業日のカレンダー。変更できない（作ったあとは中身が変わらない）。

    >>> cal = BusinessCalendar.STANDARD                       # 土日祝休み
    >>> company = BusinessCalendar.GOVERNMENT.with_closed_days([datetime.date(2026, 8, 13)])
    >>> d = cal.add_business_days(datetime.date(2026, 12, 25), 3)
    """

    #: 土曜
    OFF_SAT = 0x01
    #: 日曜
    OFF_SUN = 0x02
    #: 祝日・休日
    OFF_HOLIDAY = 0x04
    #: 12/29〜1/3（官公庁・多くの会社）
    OFF_YEAREND = 0x08
    #: 12/31〜1/3（銀行）
    OFF_BANK = 0x10

    #: 土日祝休み
    STANDARD = None
    #: 土日祝と 12/29〜1/3 が休み
    GOVERNMENT = None
    #: 土日祝と 12/31〜1/3 が休み（銀行）
    BANK = None

    __slots__ = ("_flags", "_closed_days")

    def __init__(self, flags=0, closed_days=()):
        self._flags = flags
        self._closed_days = frozenset(to_date(d, "closed_days") for d in closed_days)

    @staticmethod
    def of(flags):
        """OFF_* の組み合わせから作る。"""
        return BusinessCalendar(flags)

    def with_closed_days(self, days):
        """会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す。"""
        return BusinessCalendar(self._flags, self._closed_days | frozenset(to_date(d) for d in days))

    @property
    def flags(self):
        """OFF_* の組み合わせ。"""
        return self._flags

    @look(ek.LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY)
    def is_business_day(self, date):
        """営業日なら True。祝日を見る設定で範囲外の年は RANGE。"""
        date = to_date(date)
        w = date.weekday()
        m = date.month
        d = date.day
        f = self._flags
        if (f & self.OFF_SAT) and w == 5:
            return False
        if (f & self.OFF_SUN) and w == 6:
            return False
        if (f & self.OFF_YEAREND) and ((m == 12 and d >= 29) or (m == 1 and d <= 3)):
            return False
        if (f & self.OFF_BANK) and ((m == 12 and d == 31) or (m == 1 and d <= 3)):
            return False
        if (f & self.OFF_HOLIDAY) and Holidays.is_holiday(date):
            return False
        return date not in self._closed_days

    def _step(self, d, step):
        for _ in range(_MAX_CONSECUTIVE_OFF):
            d = plus_days(d, step)
            if self.is_business_day(d):
                return d
        raise HikariKitDateError(DateErrorKind.INVALID, "営業日が見つかりません（休みが続きすぎます）", ec.NO_BUSINESS_DAY)

    @look(ek.LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS)
    def add_business_days(self, date, n):
        """n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）。"""
        d = to_date(date)
        s = 1 if n >= 0 else -1
        for _ in range(abs(n)):
            d = self._step(d, s)
        return d

    @look(ek.LOOK_BUSINESS_CALENDAR_ADJUST)
    def adjust(self, date, mode):
        """休みの日を営業日に寄せる。営業日ならそのまま。"""
        date = to_date(date)
        if not isinstance(mode, Adjust):
            raise TypeError("mode は Adjust で指定してください: %r" % (mode,))
        if mode is Adjust.NONE or self.is_business_day(date):
            return date
        if mode is Adjust.FOLLOWING:
            return self._step(date, 1)
        if mode is Adjust.PRECEDING:
            return self._step(date, -1)
        if mode is Adjust.MODIFIED_FOLLOWING:
            f = self._step(date, 1)
            return f if f.month == date.month else self._step(date, -1)
        p = self._step(date, -1)
        return p if p.month == date.month else self._step(date, 1)

    @look(ek.LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS)
    def count_business_days(self, start, end):
        """start〜end（両端を含む）の営業日数。start が後なら負（Excel の NETWORKDAYS と同じ）。"""
        a = to_date(start, "start")
        b = to_date(end, "end")
        sign = 1
        if a > b:
            a, b = b, a
            sign = -1
        c = 0
        for o in range(a.toordinal(), b.toordinal() + 1):
            if self.is_business_day(datetime.date.fromordinal(o)):
                c += 1
        return c * sign

    @look(ek.LOOK_BUSINESS_CALENDAR_PAYMENT_DATE)
    def payment_date(self, date, closing_day, months_after, pay_day, mode):
        """締め日・支払日の計算（例: 20日締め翌月10日払い）。

        :param date: 取引日（納品日・請求日など）
        :param closing_day: 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
        :param months_after: 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
        :param pay_day: 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
        :param mode: 支払日が休みのときの寄せ方（:class:`Adjust`）
        """
        date = to_date(date)
        if closing_day < 0 or (closing_day > 31 and closing_day != 99) or pay_day < 0 or (pay_day > 31 and pay_day != 99) or months_after < 0 or months_after > 120:
            raise HikariKitDateError(DateErrorKind.INVALID, "締め日・支払日の指定が不正です", ec.BAD_PAYMENT_TERMS)
        y, m = date.year, date.month
        length = days_in_month(y, m)
        close = length if (closing_day == 0 or closing_day > length) else closing_day
        total = y * 12 + (m - 1)
        if date.day > close:
            total += 1
        total += months_after
        y, m = total // 12, total % 12 + 1
        if y > 9999:
            raise HikariKitDateError(DateErrorKind.RANGE, "日付が範囲外になりました", ec.DATE_OUT_OF_RANGE)
        length = days_in_month(y, m)
        pd = length if (pay_day == 0 or pay_day > length) else pay_day
        return self.adjust(datetime.date(y, m, pd), mode)

    @look(ek.LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH)
    def nth_business_day_of_month(self, year, month, n):
        """その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。

        n=0 や、その月の営業日の数を超える n は INVALID。
        """
        if n == 0 or month < 1 or month > 12:
            raise HikariKitDateError(DateErrorKind.INVALID, "n または月が不正です", ec.BAD_NTH_OR_MONTH)
        if year < 1 or year > 9999:
            raise HikariKitDateError(DateErrorKind.RANGE, "年が範囲外です", ec.YEAR_OUT_OF_RANGE)
        length = days_in_month(year, month)
        count = 0
        target = abs(n)
        for i in range(1, length + 1):
            d = datetime.date(year, month, i if n > 0 else length + 1 - i)
            if self.is_business_day(d):
                count += 1
                if count == target:
                    return d
        raise HikariKitDateError(DateErrorKind.INVALID, "%d年%d月の営業日は %d 日しかありません" % (year, month, count), ec.NOT_ENOUGH_BUSINESS_DAYS)

    def first_business_day_of_month(self, year, month):
        """その月の最初の営業日。"""
        return self.nth_business_day_of_month(year, month, 1)

    def last_business_day_of_month(self, year, month):
        """その月の最後の営業日（月末の営業日）。"""
        return self.nth_business_day_of_month(year, month, -1)


BusinessCalendar.STANDARD = BusinessCalendar.of(
    BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN | BusinessCalendar.OFF_HOLIDAY)
BusinessCalendar.GOVERNMENT = BusinessCalendar.of(
    BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN | BusinessCalendar.OFF_HOLIDAY
    | BusinessCalendar.OFF_YEAREND)
BusinessCalendar.BANK = BusinessCalendar.of(
    BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN | BusinessCalendar.OFF_HOLIDAY
    | BusinessCalendar.OFF_BANK)
