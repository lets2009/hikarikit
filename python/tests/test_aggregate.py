import unittest

from hikarikit.aggregate import Period, Age, Histogram, Cross, Group

from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "aggregate.period.period_of": ("string enum string", "string", lambda a, b, c: Period.period_of(a, b, c)),
    "aggregate.period.list_periods": ("string string enum string", "list:string", lambda a, b, c, d: Period.list_periods(a, b, c, d)),
    "aggregate.period.by_period": ("table enum string", "table", lambda a, b, c: Period.by_period(a, b, c)),
    "aggregate.age.age_band": ("int int int", "string", lambda a, b, c: Age.age_band(a, b, c)),
    "aggregate.age.by_age_band": ("list:string string int int", "table", lambda a, b, c, d: Age.by_age_band(a, b, c, d)),
    "aggregate.histogram.bins": ("list:string string", "table", lambda a, b: Histogram.bins(a, b)),
    "aggregate.histogram.class_of": ("string string string int", "list:string", lambda a, b, c, d: Histogram.class_of(a, b, c, d)),
    "aggregate.cross.crosstab": ("table string", "table", lambda a, b: Cross.crosstab(a, b)),
    "aggregate.group.group_by": ("table string", "table", lambda a, b: Group.group_by(a, b)),
}


class AggregateVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(9, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class AggregateApiTest(unittest.TestCase):
    def test_期間の名前(self):
        self.assertEqual("2026-Q3", Period.period_of("2026-10-20", 3, "start=4"))
        self.assertEqual("2026-12", Period.period_of("2026-12-20", 7, "closing=20"))
        self.assertEqual("2027-01", Period.period_of("2026-12-21", 7, "closing=20"))
        self.assertEqual("2026-12", Period.period_of("2026-12-21", 7, "closing=20;naming=1"))

    def test_年齢階級と度数分布(self):
        self.assertEqual("35-39", Age.age_band(37, 5, 65))
        self.assertEqual("65+", Age.age_band(70, 5, 65))
        self.assertEqual([["0", "10", "2"], ["10", "20", "2"], ["20", "30", "1"]], Histogram.bins(["1", "5", "11", "12", "25"], "width=10"))

    def test_月度の指定の誤り(self):
        with self.assertRaises(HikariKitError) as cm:
            Period.period_of("2026-12-20", 7, "closing=29;naming=1")
        self.assertEqual("!INVALID@naming", cm.exception.code)
