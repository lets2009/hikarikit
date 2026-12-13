import unittest

from hikarikit.delta import Diff
from hikarikit.bizcore import HikariKitError
from .vectors import check_wire

TABLES = ["delta_diff.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "delta.diff.added": ("table table string", "table", lambda a, b, c: Diff.added(a, b, c)),
    "delta.diff.changed_columns": ("table table string", "table", lambda a, b, c: Diff.changed_columns(a, b, c)),
    "delta.diff.changed_rows": ("table table string", "table", lambda a, b, c: Diff.changed_rows(a, b, c)),
    "delta.diff.deleted": ("table table string", "table", lambda a, b, c: Diff.deleted(a, b, c)),
    "delta.diff.diff": ("table table string", "table", lambda a, b, c: Diff.diff(a, b, c)),
    "delta.diff.is_same": ("table table string", "bool", lambda a, b, c: Diff.is_same(a, b, c)),
    "delta.diff.summary": ("table table string", "list:int", lambda a, b, c: Diff.summary(a, b, c)),
}


class DeltaVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(7, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 300)

    def test_差分(self):
        before = [["1", "a"], ["2", "b"], ["3", "c"]]
        after = [["1", "a"], ["2", "bb"], ["4", "d"]]
        self.assertEqual([["4", "d"]], Diff.added(before, after, "key=1"))
        self.assertEqual([["3", "c"]], Diff.deleted(before, after, "key=1"))
        self.assertEqual([1, 1, 1, 1], Diff.summary(before, after, "key=1"))
        self.assertFalse(Diff.is_same(before, after, "key=1"))
        self.assertTrue(Diff.is_same(before, before, "key=1"))

    def test_spec(self):
        with self.assertRaises(HikariKitError) as cm:
            Diff.diff([], [], "")
        self.assertEqual("!INVALID@key", cm.exception.code)
