"""dates の守り（型の検査・元号の端）。mutation の対象（test_dates_boundary*）に入るよう分けてある。"""

import datetime
import unittest

from hikarikit.dates import BusinessCalendar, Era, Wareki


class Guards(unittest.TestCase):
    def test_business_calendar(self):
        cal = BusinessCalendar.of(BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN)
        self.assertEqual(cal.flags, 3)
        with self.assertRaises(TypeError):
            cal.adjust(datetime.date(2026, 1, 5), "following")

    def test_wareki(self):
        with self.assertRaises(TypeError):
            Wareki.to_date("令和", 1, 5, 1)
        with self.assertRaises(TypeError):
            Wareki.format(datetime.date(2026, 1, 1), "kanji")
        # 1873-01-01（明治 6 年）は範囲の下端。明治に当たる
        self.assertIs(Wareki.era_of(datetime.date(1873, 1, 1)), Era.MEIJI)
        self.assertIs(Wareki.era_of(datetime.date(1912, 7, 29)), Era.MEIJI)


if __name__ == "__main__":
    unittest.main()
