"""会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合）。"""

import datetime
import unittest

from hikarikit.dates import DateErrorKind
from hikarikit.dates_calendar import Calendar as K
from hikarikit.dates_calendar import HikariKitCalendarError, HolidayList as H

from .vectors import check_functions, date_arg

D = date_arg
TABLES = ["dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
          "dates_ext_holidays.tsv", "dates_ext_hours.tsv"]

FNS = {
    "dates.calendar.normalize": lambda a, b, c, d, e: K.normalize(a),
    "dates.calendar.is_business_day": lambda a, b, c, d, e: K.is_business_day(D(a), b),
    "dates.calendar.closed_reason": lambda a, b, c, d, e: K.closed_reason(D(a), b),
    "dates.calendar.next_business_day": lambda a, b, c, d, e: K.next_business_day(D(a), b),
    "dates.calendar.prev_business_day": lambda a, b, c, d, e: K.prev_business_day(D(a), b),
    "dates.calendar.add_business_days": lambda a, b, c, d, e: K.add_business_days(D(a), int(b), c),
    "dates.calendar.adjust": lambda a, b, c, d, e: K.adjust(D(a), int(b), c),
    "dates.calendar.count_business_days": lambda a, b, c, d, e: K.count_business_days(D(a), D(b), c),
    "dates.calendar.list_business_days": lambda a, b, c, d, e: K.list_business_days(D(a), D(b), c),
    "dates.calendar.list_closed_days": lambda a, b, c, d, e: K.list_closed_days(D(a), D(b), c),
    "dates.calendar.business_days_in_month": lambda a, b, c, d, e: K.business_days_in_month(int(a), int(b), c),
    "dates.calendar.nth_business_day": lambda a, b, c, d, e: K.nth_business_day(int(a), int(b), int(c), d),
    "dates.calendar.last_business_day": lambda a, b, c, d, e: K.last_business_day(int(a), int(b), c),
    "dates.calendar.add_business_minutes": lambda a, b, c, d, e: K.add_business_minutes(a, int(b), c, d),
    "dates.calendar.business_minutes_between": lambda a, b, c, d, e: K.business_minutes_between(a, b, c, d),
    "dates.holidays.list_year": lambda a, b, c, d, e: H.list_year(int(a)),
    "dates.holidays.list_range": lambda a, b, c, d, e: H.list_range(D(a), D(b)),
    "dates.holidays.next_holiday": lambda a, b, c, d, e: [H.next_holiday(D(a))],
}


class DatesCalendarVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(18, len(FNS))
        self.assertTrue(check_functions(self, TABLES, FNS) > 1500)


class DatesCalendarApiTest(unittest.TestCase):
    def test_定義の誤りは場所つき(self):
        with self.assertRaises(HikariKitCalendarError) as cm:
            K.normalize("base=std;yearly=12-29..01-03,13-01")
        self.assertEqual(DateErrorKind.INVALID, cm.exception.kind)
        self.assertEqual("yearly:2", cm.exception.where)
        with self.assertRaises(HikariKitCalendarError) as cm:
            K.normalize("foo=1")
        self.assertEqual("foo", cm.exception.where)

    def test_日付型で受け渡す(self):
        self.assertEqual(datetime.date(2026, 12, 30), K.add_business_days(datetime.date(2026, 12, 25), 3, "base=std"))
        self.assertIsNone(K.closed_reason(datetime.date(2026, 12, 10), "base=std"))
        self.assertEqual("土曜", K.closed_reason(datetime.date(2026, 12, 12), "base=std"))
        self.assertEqual(["2027-01-01", "元日"], H.next_holiday(datetime.date(2026, 12, 9)))


if __name__ == "__main__":
    unittest.main()
