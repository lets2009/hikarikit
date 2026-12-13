import unittest

from hikarikit.decimal_format import Binary, Packed, Zoned
from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["decimal_format_packed.tsv", "decimal_format_zoned.tsv", "decimal_format_binary.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "decimal_format.packed.encode": ("long int bool enum enum", "bytes", lambda v, d, s, p, o: Packed.encode(v, d, s, p, o)),
    "decimal_format.packed.decode": ("bytes enum bool", "long", lambda b, st, s: Packed.decode(b, st, s)),
    "decimal_format.packed.is_valid": ("bytes enum bool", "bool", lambda b, st, s: Packed.is_valid(b, st, s)),
    "decimal_format.zoned.encode": ("long int bool enum enum enum", "bytes", lambda v, d, s, st, p, o: Zoned.encode(v, d, s, st, p, o)),
    "decimal_format.zoned.decode": ("bytes enum bool", "long", lambda b, st, s: Zoned.decode(b, st, s)),
    "decimal_format.zoned.is_valid": ("bytes enum bool", "bool", lambda b, st, s: Zoned.is_valid(b, st, s)),
    "decimal_format.binary.size": ("int enum", "int", lambda d, t: Binary.size(d, t)),
    "decimal_format.binary.encode": ("long int bool enum enum enum", "bytes", lambda v, d, s, e, t, o: Binary.encode(v, d, s, e, t, o)),
    "decimal_format.binary.decode": ("bytes int bool enum enum bool", "long", lambda b, d, s, e, t, c: Binary.decode(b, d, s, e, t, c)),
}


class DecimalFormatVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(9, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 2000)

    def test_書き出しと読み取りの例(self):
        self.assertEqual(bytes.fromhex("12345d"), Packed.encode(-12345, 5, True, 0, 0))
        self.assertEqual(-12345, Packed.decode(bytes.fromhex("12345d"), 0, True))
        self.assertEqual(bytes.fromhex("f1f2d3"), Zoned.encode(-123, 3, True, 0, 0, 0))
        self.assertEqual(bytes.fromhex("e23b"), Binary.encode(123451, 2, True, 0, 0, 2))
        self.assertEqual(-7621, Binary.decode(bytes.fromhex("e23b"), 2, True, 0, 0, False))
        self.assertTrue(Packed.is_valid(b"\x12\x34\x5c", 0, True))
        self.assertFalse(Packed.is_valid(b"\x12\x34\x5a", 0, True))

    def test_誤りは_bizcore_の例外だけ(self):
        for f, kind in ((lambda: Packed.decode(b"", 0, True), "PARSE"), (lambda: Packed.decode(b"\x12\x3a", 0, True), "PARSE"),
                        (lambda: Packed.encode(1, 19, True, 0, 0), "INVALID"), (lambda: Packed.encode(100, 2, True, 0, 0), "RANGE"),
                        (lambda: Zoned.decode(b"", 0, True), "PARSE"), (lambda: Binary.decode(b"\x00", 2, True, 0, 0, False), "PARSE"),
                        (lambda: Binary.size(5, 2), "INVALID")):
            with self.assertRaises(HikariKitError) as cm:
                f()
            self.assertEqual(kind, cm.exception.kind.value)

