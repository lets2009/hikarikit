"""日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合）。"""

import datetime
import unittest

from hikarikit.dates import DateErrorKind, HikariKitDateError
from hikarikit.dates_calc import DateCalc as C

from .vectors import check_functions, date_arg

D = date_arg
TABLES = ["dates_ext_calc_%s.tsv" % n for n in ("weekday", "add", "diff", "month", "week", "fiscal", "period", "era")]

FNS = {
    "dates.calc.weekday": lambda a, b, c, d, e: C.weekday(D(a), int(b)),
    "dates.calc.weekday_name": lambda a, b, c, d, e: C.weekday_name(D(a), int(b)),
    "dates.calc.is_weekend": lambda a, b, c, d, e: C.is_weekend(D(a)),
    "dates.calc.next_weekday": lambda a, b, c, d, e: C.next_weekday(D(a), int(b), c == "true"),
    "dates.calc.prev_weekday": lambda a, b, c, d, e: C.prev_weekday(D(a), int(b), c == "true"),
    "dates.calc.nth_weekday": lambda a, b, c, d, e: C.nth_weekday(int(a), int(b), int(c), int(d)),
    "dates.calc.add_days": lambda a, b, c, d, e: C.add_days(D(a), int(b)),
    "dates.calc.add_weeks": lambda a, b, c, d, e: C.add_weeks(D(a), int(b)),
    "dates.calc.add_months": lambda a, b, c, d, e: C.add_months(D(a), int(b), int(c)),
    "dates.calc.add_years": lambda a, b, c, d, e: C.add_years(D(a), int(b), int(c)),
    "dates.calc.add_ymd": lambda a, b, c, d, e: C.add_ymd(D(a), int(b), int(c), int(d), int(e)),
    "dates.calc.diff_days": lambda a, b, c, d, e: C.diff_days(D(a), D(b)),
    "dates.calc.diff_weeks": lambda a, b, c, d, e: C.diff_weeks(D(a), D(b)),
    "dates.calc.diff_months": lambda a, b, c, d, e: C.diff_months(D(a), D(b)),
    "dates.calc.diff_years": lambda a, b, c, d, e: C.diff_years(D(a), D(b)),
    "dates.calc.diff_ymd": lambda a, b, c, d, e: C.diff_ymd(D(a), D(b)),
    "dates.calc.first_of_month": lambda a, b, c, d, e: C.first_of_month(D(a)),
    "dates.calc.end_of_month": lambda a, b, c, d, e: C.end_of_month(D(a)),
    "dates.calc.days_in_month": lambda a, b, c, d, e: C.days_in_month(int(a), int(b)),
    "dates.calc.is_leap_year": lambda a, b, c, d, e: C.is_leap_year(int(a)),
    "dates.calc.day_of_year": lambda a, b, c, d, e: C.day_of_year(D(a)),
    "dates.calc.add_year_month": lambda a, b, c, d, e: C.add_year_month(a, int(b)),
    "dates.calc.diff_year_month": lambda a, b, c, d, e: C.diff_year_month(a, b),
    "dates.calc.list_year_months": lambda a, b, c, d, e: C.list_year_months(a, b),
    "dates.calc.week_start": lambda a, b, c, d, e: C.week_start(D(a), int(b)),
    "dates.calc.week_end": lambda a, b, c, d, e: C.week_end(D(a), int(b)),
    "dates.calc.iso_week": lambda a, b, c, d, e: C.iso_week(D(a)),
    "dates.calc.iso_week_year": lambda a, b, c, d, e: C.iso_week_year(D(a)),
    "dates.calc.week_of_month": lambda a, b, c, d, e: C.week_of_month(D(a), int(b)),
    "dates.calc.fiscal_year": lambda a, b, c, d, e: C.fiscal_year(D(a), int(b)),
    "dates.calc.fiscal_year_start": lambda a, b, c, d, e: C.fiscal_year_start(int(a), int(b)),
    "dates.calc.fiscal_year_end": lambda a, b, c, d, e: C.fiscal_year_end(int(a), int(b)),
    "dates.calc.fiscal_quarter": lambda a, b, c, d, e: C.fiscal_quarter(D(a), int(b)),
    "dates.calc.quarter_start": lambda a, b, c, d, e: C.quarter_start(D(a), int(b)),
    "dates.calc.quarter_end": lambda a, b, c, d, e: C.quarter_end(D(a), int(b)),
    "dates.calc.fiscal_half": lambda a, b, c, d, e: C.fiscal_half(D(a), int(b)),
    "dates.calc.overlaps": lambda a, b, c, d, e: C.overlaps(D(a), D(b), D(c), D(d)),
    "dates.calc.overlap_days": lambda a, b, c, d, e: C.overlap_days(D(a), D(b), D(c), D(d)),
    "dates.calc.list_days": lambda a, b, c, d, e: C.list_days(D(a), D(b), int(c)),
    "dates.calc.is_valid_date": lambda a, b, c, d, e: C.is_valid_date(a),
    "dates.wareki.era_of": lambda a, b, c, d, e: C.era_of(D(a)),
    "dates.wareki.era_year": lambda a, b, c, d, e: C.era_year(D(a)),
    "dates.wareki.eras": lambda a, b, c, d, e: C.eras(),
    "dates.wareki.to_seireki": lambda a, b, c, d, e: C.to_seireki(a, int(b)),
    "dates.calc.eto_of_year": lambda a, b, c, d, e: C.eto_of_year(int(a)),
    "dates.calc.eto_of_day": lambda a, b, c, d, e: C.eto_of_day(D(a)),
    "dates.ages.school_grade": lambda a, b, c, d, e: C.school_grade(D(a), D(b)),
}


class DatesCalcVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(47, len(FNS))
        n = check_functions(self, TABLES, FNS)
        self.assertTrue(n > 3000)


class DatesCalcApiTest(unittest.TestCase):
    def test_日付型で受け渡す(self):
        self.assertEqual(datetime.date(2026, 2, 28), C.add_months(datetime.date(2026, 1, 31), 1))
        self.assertEqual(datetime.date(2026, 3, 3), C.add_months(datetime.date(2026, 1, 31), 1, C.END_OVERFLOW))
        self.assertEqual([1, 1, 1], C.diff_ymd(datetime.date(2026, 1, 31), datetime.date(2027, 3, 1)))
        self.assertEqual("令和", C.era_of(datetime.datetime(2026, 12, 10, 23, 59)))   # datetime は日付部分だけ
        with self.assertRaises(TypeError):
            C.add_days("2026-01-01", 1)

    def test_範囲とエラーの種類(self):
        with self.assertRaises(HikariKitDateError) as cm:
            C.add_days(datetime.date(9999, 12, 31), 1)
        self.assertEqual(DateErrorKind.RANGE, cm.exception.kind)
        with self.assertRaises(HikariKitDateError) as cm:
            C.nth_weekday(2026, 2, 5, 1)
        self.assertEqual(DateErrorKind.INVALID, cm.exception.kind)
        with self.assertRaises(HikariKitDateError) as cm:
            C.era_of(datetime.date(1872, 12, 31))
        self.assertEqual(DateErrorKind.RANGE, cm.exception.kind)

    def test_一覧は3700個まで(self):
        self.assertEqual(3653, len(C.list_days(datetime.date(2026, 1, 1), datetime.date(2036, 1, 1), 127)))
        with self.assertRaises(HikariKitDateError):
            C.list_days(datetime.date(2000, 1, 1), datetime.date(2020, 1, 1), 127)


if __name__ == "__main__":
    unittest.main()
