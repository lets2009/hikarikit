import unittest

from hikarikit.allocate import Average, Price, Split
from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["allocate_split.tsv", "allocate_price.tsv", "allocate_average.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "allocate.split.by_ratio": ("long list:long enum", "list:long", lambda t, w, r: Split.by_ratio(t, w, r)),
    "allocate.split.equal": ("long int enum", "list:long", lambda t, n, r: Split.equal(t, n, r)),
    "allocate.split.discount": ("list:long long enum", "list:long", lambda a, d, r: Split.discount(a, d, r)),
    "allocate.split.tax_to_lines": ("list:long int enum enum", "table", lambda n, rate, m, r: Split.tax_to_lines(n, rate, m, r)),
    "allocate.price.line_total": ("string string enum", "long", lambda p, q, m: Price.line_total(p, q, m)),
    "allocate.price.apply_rate": ("long string enum", "long", lambda a, r, m: Price.apply_rate(a, r, m)),
    "allocate.price.discount": ("long enum string enum", "long", lambda a, k, v, m: Price.discount(a, k, v, m)),
    "allocate.price.margin_to_markup": ("string int enum", "string", lambda x, s, m: Price.margin_to_markup(x, s, m)),
    "allocate.price.markup_to_margin": ("string int enum", "string", lambda x, s, m: Price.markup_to_margin(x, s, m)),
    "allocate.price.price_from_cost": ("long enum string enum", "long", lambda c, k, p, m: Price.price_from_cost(c, k, p, m)),
    "allocate.average.weighted": ("list:string list:string int enum", "string", lambda p, q, s, m: Average.weighted(p, q, s, m)),
    "allocate.average.moving": ("table int enum", "table", lambda r, s, m: Average.moving(r, s, m)),
    "allocate.average.total": ("table string int enum", "list:string", lambda r, i, s, m: Average.total(r, i, s, m)),
}


class AllocateVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(13, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 1000)

    def test_値引きの配分は行の金額に収まる(self):
        # 1 円ずつ寄せると行の金額を超える所は、次の行（3 は前の行）へ回す
        self.assertEqual([0, 0, 1], Split.discount([1, 1, 1], 2, 1))
        self.assertEqual([1, 0, 0], Split.discount([1, 1, 1], 2, 2))
        self.assertEqual([0, 1, 1], Split.discount_shares([1, 1, 1], 2, 2))
        self.assertEqual([1, 1, 0, 0], Split.discount_shares([3, 3, 3, 1], 2, 3))
        for mode in range(4):
            for amounts in ([1000, 2000, 3000], [0, 5, 0, 5], [3, 3, 3, 1], [7]):
                for d in range(0, sum(amounts) + 1, max(1, sum(amounts) // 17)):
                    sh = Split.discount_shares(amounts, d, mode)
                    self.assertEqual(d, sum(sh))
                    self.assertTrue(all(0 <= s <= a for s, a in zip(sh, amounts)))

    def test_値引きの配分の誤り(self):
        for args in (([], 0, 0), ([1, -1], 0, 0), ([1, 2], 4, 0), ([1, 2], -1, 0), ([1, 2], 1, 4)):
            with self.assertRaises(HikariKitError) as cm:
                Split.discount_shares(*args)
            self.assertEqual("INVALID", cm.exception.kind.value)
        self.assertEqual([0, 0], Split.discount_shares([0, 0], 0, 3))

    def test_按分と単価の例(self):
        self.assertEqual([34, 33, 33], Split.by_ratio(100, [1, 1, 1], 0))
        self.assertEqual([["1000", "100", "1100"]], Split.tax_to_lines([1000], 10, 1, 0))
        self.assertEqual(31, Price.line_total("12.345", "2.5", 1))
        self.assertEqual("25.00", Price.margin_to_markup("20", 2, 1))
        self.assertEqual(["110.00", "550", "15.000", "1650"], Average.total([["I", "10", "1000"], ["I", "10", "1200"]], "5", 2, 1))

    def test_内部の例外を出さない(self):
        for rows in ([[]], [["I"]], [["O", "1"]], [[""]]):
            for f in (lambda r: Average.moving(r, 2, 1), lambda r: Average.total(r, "1", 2, 1)):
                with self.assertRaises(HikariKitError):
                    f(rows)

