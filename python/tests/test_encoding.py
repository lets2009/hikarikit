import unittest

from hikarikit.encoding import Bom, Convert, Cp932, Custom, Ebcdic, Utf16, Utf8

from .vectors import check_wire

TABLES = ["encoding_utf.tsv", "encoding_cp932.tsv", "encoding_ebcdic.tsv", "encoding_custom.tsv"]

#: python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
FNS = {
        "encoding.convert.apply_replace_table": ("string string", "string", lambda a, b: Convert.apply_replace_table(a, b)),
        "encoding.utf8.encode": ("string", "bytes", lambda a: Utf8.encode(a)),
        "encoding.utf8.decode": ("bytes", "string", lambda a: Utf8.decode(a)),
        "encoding.utf8.is_valid": ("bytes", "bool", lambda a: Utf8.is_valid(a)),
        "encoding.utf16.encode": ("string enum bool", "bytes", lambda a, b, c: Utf16.encode(a, b, c)),
        "encoding.utf16.decode": ("bytes enum", "string", lambda a, b: Utf16.decode(a, b)),
        "encoding.bom.detect": ("bytes", "string", lambda a: Bom.detect(a)),
        "encoding.bom.strip": ("bytes", "bytes", lambda a: Bom.strip(a)),
        "encoding.cp932.encode": ("string enum string", "bytes", lambda a, b, c: Cp932.encode(a, b, c)),
        "encoding.cp932.find_unconvertible": ("string string", "long", lambda a, b: Cp932.find_unconvertible(a, b)),
        "encoding.cp932.decode": ("bytes enum", "string", lambda a, b: Cp932.decode(a, b)),
        "encoding.ebcdic.encode": ("string enum enum", "bytes", lambda a, b, c: Ebcdic.encode(a, b, c)),
        "encoding.ebcdic.decode": ("bytes enum enum", "string", lambda a, b, c: Ebcdic.decode(a, b, c)),
        "encoding.ebcdic.find_unconvertible": ("string enum", "long", lambda a, b: Ebcdic.find_unconvertible(a, b)),
        "encoding.ebcdic.is_valid": ("bytes enum", "bool", lambda a, b: Ebcdic.is_valid(a, b)),
        "encoding.custom.check_table": ("string", "long", lambda a: Custom.check_table(a)),
        "encoding.custom.encode": ("string string enum", "bytes", lambda a, b, c: Custom.encode(a, b, c)),
        "encoding.custom.decode": ("bytes string enum", "string", lambda a, b, c: Custom.decode(a, b, c)),
}


class EncodingVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(18, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 500)

    def test_API_の例(self):
        from hikarikit.bizcore import HikariKitError
        self.assertEqual(bytes.fromhex("fbfc8bb48740"), Cp932.encode("髙橋①", 0, ""))
        self.assertEqual("髙橋①", Cp932.decode(bytes.fromhex("fbfc8bb48740"), 0))
        self.assertEqual("utf8", Bom.detect(bytes.fromhex("efbbbf41")))
        self.assertEqual(bytes.fromhex("feff3042"), Utf16.encode("あ", 0, True))
        self.assertEqual(bytes.fromhex("c1c2c3"), Ebcdic.encode("ABC", 37, 0))
        self.assertEqual("ABC", Ebcdic.decode(bytes.fromhex("c1c2c3"), 37, 0))
        with self.assertRaises(HikariKitError) as cm:
            Cp932.encode("a𠮷", 0, "")
        self.assertEqual("INVALID", cm.exception.kind.value)
        self.assertEqual("1", cm.exception.where)

    def test_表は実行時に_data_を読まない(self):
        import hikarikit.encoding._cp932_data as d
        self.assertIn("8140 3000 3", d.TEXT)
