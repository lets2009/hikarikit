"""日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を全件照合）。"""

import datetime
import unittest

from hikarikit.dates import DateErrorKind, HikariKitDateError
from hikarikit.dates_text import DateText as T

from .vectors import check_functions, date_arg

D = date_arg
TABLES = ["dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"]

FNS = {
    "dates.text.parse_date": lambda a, b, c, d, e: T.parse_date(a),
    "dates.text.format_date": lambda a, b, c, d, e: T.format_date(D(a), b),
    "dates.text.format_range": lambda a, b, c, d, e: T.format_range(D(a), D(b), int(c)),
    "dates.text.parse_year_month": lambda a, b, c, d, e: T.parse_year_month(a),
    "dates.text.format_year_month": lambda a, b, c, d, e: T.format_year_month(a, int(b)),
}


class DatesTextVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(5, len(FNS))
        self.assertTrue(check_functions(self, TABLES, FNS) > 800)


class DatesTextApiTest(unittest.TestCase):
    def test_読み取りは日付型で返す(self):
        self.assertEqual(datetime.date(2026, 1, 5), T.parse_date("令和8年1月5日（月）"))
        self.assertEqual(datetime.date(2019, 5, 1), T.parse_date("令和元年5月1日"))

    def test_誤りの種類(self):
        for text, kind in (("1/5", DateErrorKind.PARSE), ("2026/2/30", DateErrorKind.INVALID),
                           ("2026年1月5日(火)", DateErrorKind.INVALID), ("平成32年1月1日", DateErrorKind.INVALID)):
            with self.assertRaises(HikariKitDateError, msg=text) as cm:
                T.parse_date(text)
            self.assertEqual(kind, cm.exception.kind, text)

    def test_書式(self):
        self.assertEqual("令和8年12月10日(木)", T.format_date(datetime.date(2026, 12, 10), 'ggge年m月d日(aaa)'))
        self.assertEqual("2026年4月1日〜30日", T.format_range(datetime.date(2026, 4, 1), datetime.date(2026, 4, 30), T.RANGE_SEIREKI_SHORT))


if __name__ == "__main__":
    unittest.main()
