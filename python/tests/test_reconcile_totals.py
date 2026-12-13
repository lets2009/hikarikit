import unittest

from hikarikit.reconcile_totals import Totals
from hikarikit.bizcore import ErrorKind, HikariKitError
from .vectors import check_wire

TABLES = ["reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "reconcile_totals.total.block_hashes": ("table int string", "table", lambda a, b, c: Totals.block_hashes(a, b, c)),
    "reconcile_totals.total.column_hash": ("table int string", "string", lambda a, b, c: Totals.column_hash(a, b, c)),
    "reconcile_totals.total.column_hash_ordered": ("table int string", "string", lambda a, b, c: Totals.column_hash_ordered(a, b, c)),
    "reconcile_totals.total.column_sum": ("table int string", "string", lambda a, b, c: Totals.column_sum(a, b, c)),
    "reconcile_totals.total.compare_totals": ("table table", "table", lambda a, b: Totals.compare_totals(a, b)),
    "reconcile_totals.total.control_totals": ("table string string", "table", lambda a, b, c: Totals.control_totals(a, b, c)),
    "reconcile_totals.total.group_totals": ("table int int string", "table", lambda a, b, c, d: Totals.group_totals(a, b, c, d)),
    "reconcile_totals.total.row_hash": ("list:string string", "string", lambda a, b: Totals.row_hash(a, b)),
    "reconcile_totals.total.sha256_hex": ("string", "string", lambda a: Totals.sha256_hex(a)),
    "reconcile_totals.total.table_hash": ("table string", "string", lambda a, b: Totals.table_hash(a, b)),
    "reconcile_totals.total.table_hash_ordered": ("table string", "string", lambda a, b: Totals.table_hash_ordered(a, b)),
    "reconcile_totals.total.unmatched_rows": ("table table string", "table", lambda a, b, c: Totals.unmatched_rows(a, b, c)),
}


class ReconcileTotalsVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(12, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 400)

    def test_ハッシュと合計(self):
        self.assertEqual("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", Totals.sha256_hex("abc"))
        t = [["1,000"], ["500.50"], ["△100"]]
        self.assertEqual("1400.50", Totals.column_sum(t, 1, ""))
        self.assertEqual(Totals.column_hash([["a"], ["b"]], 1, ""), Totals.column_hash([["b"], ["a"]], 1, ""))

    def test_途中が64ビットを超えても答えが入れば返す(self):
        t = [["9223372036854775808"], ["-9223372036854775807"]]
        self.assertEqual("1", Totals.column_sum(t, 1, ""))
        with self.assertRaises(HikariKitError) as cm:
            Totals.column_sum([["9223372036854775807"], ["1"]], 1, "")
        self.assertEqual(ErrorKind.RANGE, cm.exception.kind)

    def test_表の形(self):
        with self.assertRaises(HikariKitError) as cm:
            Totals.compare_totals([["1", "sum"]], [])
        self.assertEqual(ErrorKind.PROTOCOL, cm.exception.kind)
