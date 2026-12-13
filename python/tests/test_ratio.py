import unittest

from hikarikit.ratio import Rate, Series


from .vectors import check_wire

TABLES = ["ratio_rate.tsv", "ratio_series.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "ratio.rate.percent": ("string string enum int enum", "string", lambda a, b, c, d, e: Rate.percent(a, b, c, d, e)),
    "ratio.rate.share": ("list:string int enum", "list:string", lambda a, b, c: Rate.share(a, b, c)),
    "ratio.rate.share_fit": ("list:string int", "list:string", lambda a, b: Rate.share_fit(a, b)),
    "ratio.rate.growth": ("string string int enum", "string", lambda a, b, c, d: Rate.growth(a, b, c, d)),
    "ratio.rate.achievement": ("string string string int enum", "string", lambda a, b, c, d, e: Rate.achievement(a, b, c, d, e)),
    "ratio.rate.contribution": ("list:string list:string enum int enum", "list:string", lambda a, b, c, d, e: Rate.contribution(a, b, c, d, e)),
    "ratio.rate.series_change": ("table int int enum", "table", lambda a, b, c, d: Rate.series_change(a, b, c, d)),
    "ratio.series.moving_average": ("list:string int int int enum", "list:string", lambda a, b, c, d, e: Series.moving_average(a, b, c, d, e)),
    "ratio.series.cumulative": ("list:string", "list:string", lambda a: Series.cumulative(a)),
    "ratio.series.cumulative_share": ("list:string int enum", "list:string", lambda a, b, c: Series.cumulative_share(a, b, c)),
    "ratio.series.index": ("list:string int int enum", "list:string", lambda a, b, c, d: Series.index(a, b, c, d)),
}


class RatioVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(11, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class RatioApiTest(unittest.TestCase):
    def test_割合と最大剰余法(self):
        self.assertEqual("33.33", Rate.percent("1", "3", 0, 2, 1))
        self.assertIsNone(Rate.percent("1", "0", 0, 2, 1))
        self.assertEqual(["33.34", "33.33", "33.33"], Rate.share_fit(["1", "1", "1"], 2))

    def test_達成率の上限は比べるだけ(self):
        self.assertEqual("100.0", Rate.achievement("150", "100", "100", 1, 1))
        # 上限（10^9 % を小数 9 桁にすると 10^18）は 64 ビットに入るが、10^15 % なら入らない。どちらも上限として比べるだけで答えは変わらない
        self.assertEqual("100.000000000", Rate.achievement("999999.999999999", "1000000", "1000000000", 9, 1))
        self.assertEqual("100.000000000", Rate.achievement("999999.999999999", "1000000", "999999999999999", 9, 1))

    def test_移動平均(self):
        self.assertEqual(["", "", "2.0", "3.0"], Series.moving_average(["1", "2", "3", "4"], 3, 0, 1, 1))
