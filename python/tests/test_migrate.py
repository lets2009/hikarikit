import unittest

from hikarikit.migrate import MigrateConvert, MigrateValue
from hikarikit.bizcore import ErrorKind, HikariKitError
from .vectors import check_wire

TABLES = ["migrate_blank_bool.tsv", "migrate_number.tsv", "migrate_text.tsv", "migrate_convert_value.tsv", "migrate_convert_table.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "migrate.convert.apply": ("table table string", "table", lambda a, b, c: MigrateConvert.apply(a, b, c)),
    "migrate.convert.apply_column": ("table int string list:string string", "table", lambda a, b, c, d, e: MigrateConvert.apply_column(a, b, c, d, e)),
    "migrate.convert.check_defs": ("table int", "int", lambda a, b: MigrateConvert.check_defs(a, b)),
    "migrate.convert.errors": ("table table string", "table", lambda a, b, c: MigrateConvert.errors(a, b, c)),
    "migrate.convert.find_overflow": ("table table string", "table", lambda a, b, c: MigrateConvert.find_overflow(a, b, c)),
    "migrate.convert.kinds": ("", "list:string", lambda: MigrateConvert.kinds()),
    "migrate.convert.value": ("string string list:string", "string", lambda a, b, c: MigrateConvert.value(a, b, c)),
    "migrate.value.fit_decimal": ("string int int enum", "string", lambda a, b, c, d: MigrateValue.fit_decimal(a, b, c, d)),
    "migrate.value.fit_int": ("string int bool", "string", lambda a, b, c: MigrateValue.fit_int(a, b, c)),
    "migrate.value.fit_text": ("string int enum enum", "string", lambda a, b, c, d: MigrateValue.fit_text(a, b, c, d)),
    "migrate.value.is_blank": ("string", "bool", lambda a: MigrateValue.is_blank(a)),
    "migrate.value.length": ("string enum", "int", lambda a, b: MigrateValue.length(a, b)),
    "migrate.value.pad": ("string int string enum", "string", lambda a, b, c, d: MigrateValue.pad(a, b, c, d)),
    "migrate.value.parse_bool": ("string", "bool", lambda a: MigrateValue.parse_bool(a)),
    "migrate.value.parse_number": ("string enum", "string", lambda a, b: MigrateValue.parse_number(a, b)),
    "migrate.value.set_scale": ("string int enum", "string", lambda a, b, c: MigrateValue.set_scale(a, b, c)),
    "migrate.value.split_part": ("string string int", "string", lambda a, b, c: MigrateValue.split_part(a, b, c)),
    "migrate.value.substr": ("string int int", "string", lambda a, b, c: MigrateValue.substr(a, b, c)),
}


class MigrateVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(18, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 2000)

    def test_値の変換(self):
        self.assertTrue(MigrateValue.is_blank("\tNULL\n"))
        self.assertIsNone(MigrateValue.parse_bool("n/a"))
        self.assertTrue(MigrateValue.parse_bool(" 有 "))
        self.assertEqual("-1234.50", MigrateValue.parse_number("△1,234.50円", 0))
        self.assertEqual("1.24", MigrateValue.set_scale("1.235", 2, 1))
        self.assertEqual("abc", MigrateValue.fit_text("abcdef", 3, 0, 0))
        self.assertEqual("B", MigrateValue.split_part("A,B,C", ",", 2))

    def test_表の一括変換(self):
        defs = [["ID", "1", "pad", "5", "0"], ["日付", "2", "wareki"]]
        got = MigrateConvert.apply([["1", "令和8年1月5日"], ["22", "R7.12.31"]], defs, "")
        self.assertEqual([["00001", "2026-01-05"], ["00022", "2025-12-31"]], got)
        self.assertEqual(2, MigrateConvert.check_defs(defs, 2))

    def test_エラーの種類と場所(self):
        with self.assertRaises(HikariKitError) as cm:
            MigrateValue.parse_number("abc", 0)
        self.assertEqual(ErrorKind.PARSE, cm.exception.kind)
        with self.assertRaises(HikariKitError) as cm:
            MigrateConvert.apply([["x"]], [["A", "1", "number"]], "")
        self.assertEqual("!INVALID@1:1", cm.exception.code)
        with self.assertRaises(HikariKitError) as cm:
            MigrateConvert.apply([["x"]], [["A", "1", "copy"]], "foo=1")
        self.assertEqual("!INVALID@foo", cm.exception.code)
