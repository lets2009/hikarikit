import unittest

from hikarikit.stats import Stats

from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "stats.basic.count": ("list:string", "int", lambda a: Stats.count(a)),
    "stats.basic.sum": ("list:string", "string", lambda a: Stats.sum(a)),
    "stats.basic.min": ("list:string", "string", lambda a: Stats.min(a)),
    "stats.basic.max": ("list:string", "string", lambda a: Stats.max(a)),
    "stats.basic.range": ("list:string", "string", lambda a: Stats.range(a)),
    "stats.basic.mean": ("list:string int enum", "string", lambda a, b, c: Stats.mean(a, b, c)),
    "stats.basic.median": ("list:string int enum", "string", lambda a, b, c: Stats.median(a, b, c)),
    "stats.basic.mode": ("list:string enum", "string", lambda a, b: Stats.mode(a, b)),
    "stats.basic.modes": ("list:string", "list:string", lambda a: Stats.modes(a)),
    "stats.basic.quantile": ("list:string string enum int enum", "string", lambda a, b, c, d, e: Stats.quantile(a, b, c, d, e)),
    "stats.basic.iqr": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.iqr(a, b, c, d)),
    "stats.basic.variance": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.variance(a, b, c, d)),
    "stats.basic.stddev": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.stddev(a, b, c, d)),
    "stats.basic.covariance": ("list:string list:string enum int enum", "string", lambda a, b, c, d, e: Stats.covariance(a, b, c, d, e)),
    "stats.basic.weighted_mean": ("list:string list:string int enum", "string", lambda a, b, c, d: Stats.weighted_mean(a, b, c, d)),
    "stats.basic.sqrt": ("string int enum", "string", lambda a, b, c: Stats.sqrt(a, b, c)),
    "stats.basic.round": ("string int enum", "string", lambda a, b, c: Stats.round(a, b, c)),
}


class StatsVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(17, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class StatsApiTest(unittest.TestCase):
    def test_平均と標準偏差(self):
        self.assertEqual("5.00", Stats.mean(["2", "4", "4", "4", "5", "5", "7", "9"], 2, 1))
        self.assertEqual("2.00", Stats.stddev(["2", "4", "4", "4", "5", "5", "7", "9"], 0, 2, 1))

    def test_途中が64ビットを超えても答えが入れば返す(self):
        m = "999999999999999"
        self.assertEqual("7", Stats.sum([m] * 9300 + ["-" + m] * 9300 + ["7"]))       # 途中の和は 9.3×10^18
        self.assertEqual("250000000000.00", Stats.variance(["0", "999999.999999999"], 0, 2, 1))   # n×Σ は 2×10^30
        with self.assertRaises(HikariKitError) as cm:                                     # 答えが入らない
            Stats.sum([m] * 9300)
        self.assertEqual("!RANGE", cm.exception.code)

    def test_値なしは_None(self):
        self.assertIsNone(Stats.min([]))
        self.assertIsNone(Stats.mean([], 2, 1))
        self.assertIsNone(Stats.mode(["1", "2", "3"], 0))
