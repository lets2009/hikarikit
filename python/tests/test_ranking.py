import unittest

from hikarikit.ranking import Rank, Abc

from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["ranking_abc.tsv", "ranking_rank.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "ranking.rank.rank": ("list:string enum enum", "list:string", lambda a, b, c: Rank.rank(a, b, c)),
    "ranking.rank.rank_table": ("table enum enum", "table", lambda a, b, c: Rank.rank_table(a, b, c)),
    "ranking.rank.top_n": ("table int enum bool", "table", lambda a, b, c, d: Rank.top_n(a, b, c, d)),
    "ranking.rank.percent_rank": ("list:string string int enum", "string", lambda a, b, c, d: Rank.percent_rank(a, b, c, d)),
    "ranking.rank.deviation_score": ("list:string int enum", "list:string", lambda a, b, c: Rank.deviation_score(a, b, c)),
    "ranking.abc.classify": ("table string", "table", lambda a, b: Abc.classify(a, b)),
    "ranking.abc.summary": ("table int enum", "table", lambda a, b, c: Abc.summary(a, b, c)),
    "ranking.abc.pareto_count": ("list:string string", "int", lambda a, b: Abc.pareto_count(a, b)),
}


class RankingVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(8, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class RankingApiTest(unittest.TestCase):
    def test_順位(self):
        self.assertEqual(["1", "2", "2", "4"], Rank.rank(["5", "20", "20", "50"], 1, 0))
        self.assertEqual(["1.0", "2.5", "2.5", "4.0"], Rank.rank(["50", "20", "20", "5"], 0, 2))

    def test_abc分析(self):
        r = Abc.classify([["a", "500"], ["b", "300"], ["c", "100"], ["d", "60"], ["e", "40"]], "a=70;b=90")
        self.assertEqual(["A", "B", "B", "C", "C"], [x[5] for x in r])
        with self.assertRaises(HikariKitError) as cm:
            Abc.classify([["a", "1"]], "a=70")
        self.assertEqual("!INVALID@b", cm.exception.code)
