import unittest

from hikarikit.codemap import CodeMap
from hikarikit.bizcore import ErrorKind, HikariKitError
from .vectors import check_wire

TABLES = ["codemap_apply.tsv", "codemap_check.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "codemap.map.apply": ("string table string", "string", lambda a, b, c: CodeMap.apply(a, b, c)),
    "codemap.map.apply_all": ("list:string table string", "list:string", lambda a, b, c: CodeMap.apply_all(a, b, c)),
    "codemap.map.apply_column": ("table int table string", "table", lambda a, b, c, d: CodeMap.apply_column(a, b, c, d)),
    "codemap.map.check": ("table string", "table", lambda a, b: CodeMap.check(a, b)),
    "codemap.map.compose": ("table table string", "table", lambda a, b, c: CodeMap.compose(a, b, c)),
    "codemap.map.find_cycles": ("table string", "table", lambda a, b: CodeMap.find_cycles(a, b)),
    "codemap.map.invert": ("table string", "table", lambda a, b: CodeMap.invert(a, b)),
    "codemap.map.many_to_one": ("table string", "table", lambda a, b: CodeMap.many_to_one(a, b)),
    "codemap.map.normalize_key": ("string int", "string", lambda a, b: CodeMap.normalize_key(a, b)),
    "codemap.map.one_to_many": ("table string", "table", lambda a, b: CodeMap.one_to_many(a, b)),
    "codemap.map.unmapped": ("list:string table string", "list:string", lambda a, b, c: CodeMap.unmapped(a, b, c)),
    "codemap.map.unused": ("list:string table string", "list:string", lambda a, b, c: CodeMap.unused(a, b, c)),
}


class CodemapVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(12, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 700)

    def test_適用(self):
        mp = [["A01", "N01"], ["A02", "N02"]]
        self.assertEqual("N01", CodeMap.apply("A01", mp, ""))
        self.assertEqual("Z", CodeMap.apply("Z", mp, "missing=1"))
        self.assertEqual(["N01", "N02"], CodeMap.apply_all(["A01", "A02"], mp, ""))
        with self.assertRaises(HikariKitError) as cm:
            CodeMap.apply("Q", mp, "")
        self.assertEqual(ErrorKind.INVALID, cm.exception.kind)

    def test_検査(self):
        got = CodeMap.check([["a", "b"], ["b", "a"]], "")
        self.assertEqual(["6", "6"], [r[3] for r in got])
        self.assertEqual([["1", "a"], ["1", "b"]], CodeMap.find_cycles([["a", "b"], ["b", "a"]], ""))
