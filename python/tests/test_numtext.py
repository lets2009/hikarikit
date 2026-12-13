import unittest

from hikarikit.numtext import Fixed, Format, Kanji, Parse
from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["numtext_parse.tsv", "numtext_kanji.tsv", "numtext_format.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "numtext.parse.amount": ("string enum", "long", lambda t, m: Parse.amount(t, m)),
    "numtext.parse.fixed": ("string int enum", "long", lambda t, s, m: Parse.fixed(t, s, m)),
    "numtext.kanji.parse": ("string", "long", lambda t: Kanji.parse(t)),
    "numtext.kanji.to_positional": ("long", "string", lambda n: Kanji.to_positional(n)),
    "numtext.format.fixed": ("long int bool", "string", lambda v, s, c: Format.fixed(v, s, c)),
    "numtext.format.negative": ("long enum", "string", lambda a, s: Format.negative(a, s)),
    "numtext.format.man_oku": ("long enum", "string", lambda a, s: Format.man_oku(a, s)),
    "numtext.format.to_unit": ("long enum int enum", "long", lambda a, u, s, m: Format.to_unit(a, u, s, m)),
    "numtext.format.from_unit": ("long int enum enum", "long", lambda v, s, u, m: Format.from_unit(v, s, u, m)),
    "numtext.fixed.rescale": ("long int int enum", "long", lambda v, f, t, m: Fixed.rescale(v, f, t, m)),
}


class NumtextVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(10, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 2000)

    def test_読み書きの例(self):
        self.assertEqual(350000000, Parse.amount("3億5,000万円", 1))
        self.assertEqual(-1234, Parse.amount("（１，２３４）", 1))
        self.assertEqual(123457, Parse.fixed("¥1,234.567", 2, 1))
        self.assertEqual(1234567, Kanji.parse("金壱百弐拾参万四千五百六拾七円也"))
        self.assertEqual("二〇二六", Kanji.to_positional(2026))
        self.assertEqual("-1,234.50", Format.fixed(-123450, 2, True))
        self.assertEqual("3億5,000万円", Format.man_oku(350000000, 1))
        self.assertEqual("▲1,234", Format.negative(-1234, 1))

    def test_誤りは_bizcore_の例外だけ(self):
        for f, kind in ((lambda: Parse.amount("abc", 1), "PARSE"), (lambda: Parse.amount("1,000,000,000,000,000", 1), "RANGE"),
                        (lambda: Parse.amount("1", 4), "INVALID"), (lambda: Parse.fixed("1", 10, 1), "INVALID"),
                        (lambda: Kanji.parse("三万万"), "PARSE"), (lambda: Kanji.parse("一" * 61), "PARSE"),
                        (lambda: Format.fixed(1, 19, False), "INVALID"), (lambda: Fixed.rescale(10 ** 18, 0, 0, 1), "RANGE")):
            with self.assertRaises(HikariKitError) as cm:
                f()
            self.assertEqual(kind, cm.exception.kind.value)

