import unittest

from hikarikit.fixed import Pad, Record, Width

from .vectors import check_wire

TABLES = ["fixed_width.tsv", "fixed_pad.tsv", "fixed_record.tsv"]

#: python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
FNS = {
        "fixed.width.byte_length": ("string enum", "long", lambda a, b: Width.byte_length(a, b)),
        "fixed.width.fits": ("string long enum", "bool", lambda a, b, c: Width.fits(a, b, c)),
        "fixed.width.truncate": ("string long enum", "string", lambda a, b, c: Width.truncate(a, b, c)),
        "fixed.pad.ljust": ("string long string enum enum", "string", lambda a, b, c, d, e: Pad.ljust(a, b, c, d, e)),
        "fixed.pad.rjust": ("string long string enum enum", "string", lambda a, b, c, d, e: Pad.rjust(a, b, c, d, e)),
        "fixed.pad.zero_pad": ("long long enum", "string", lambda a, b, c: Pad.zero_pad(a, b, c)),
        "fixed.record.record_length": ("string", "long", lambda a: Record.record_length(a)),
        "fixed.record.split": ("string string", "table", lambda a, b: Record.split(a, b)),
        "fixed.record.split_hex": ("bytes string", "table", lambda a, b: Record.split_hex(a, b)),
        "fixed.record.join_hex": ("string table", "bytes", lambda a, b: Record.join_hex(a, b)),
        "fixed.record.join": ("string table", "string", lambda a, b: Record.join(a, b)),
}


class FixedVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(11, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 500)

    def test_API_の例(self):
        from hikarikit.bizcore import HikariKitError
        self.assertEqual(4, Width.byte_length("あaｱ", 0))
        self.assertEqual("ab  ", Pad.ljust("ab", 4, " ", 0, 0))
        self.assertEqual("0012", Pad.zero_pad(12, 4, 0))
        rec = Record.split("ABC   あ", "a:1:6:X,b:7:2:M")
        self.assertEqual([["a", "ABC"], ["b", "あ"]], rec)
        with self.assertRaises(HikariKitError) as cm:
            Record.join("a:1:4:C", [["a", "1", "2"]])
        self.assertEqual("PROTOCOL", cm.exception.kind.value)
