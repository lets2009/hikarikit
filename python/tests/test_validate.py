import unittest

from hikarikit.validate import RuleCheck, TableCheck, ValueCheck
from .vectors import check_wire

TABLES = ["validate_value.tsv", "validate_rule.tsv", "validate_table.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "validate.rule.check_rules": ("table", "int", lambda a: RuleCheck.check_rules(a)),
    "validate.rule.check_value": ("string string list:string", "int", lambda a, b, c: RuleCheck.check_value(a, b, c)),
    "validate.rule.reasons": ("", "table", lambda: RuleCheck.reasons()),
    "validate.table.check": ("table table string", "table", lambda a, b, c: TableCheck.check(a, b, c)),
    "validate.table.check_ref": ("table list:string table list:string string", "table", lambda a, b, c, d, e: TableCheck.check_ref(a, b, c, d, e)),
    "validate.table.check_rows": ("table table string", "table", lambda a, b, c: TableCheck.check_rows(a, b, c)),
    "validate.table.check_sum": ("table table string", "table", lambda a, b, c: TableCheck.check_sum(a, b, c)),
    "validate.table.find_duplicates": ("table list:string string", "table", lambda a, b, c: TableCheck.find_duplicates(a, b, c)),
    "validate.table.summary": ("table", "table", lambda a: TableCheck.summary(a)),
    "validate.value.compare_decimal": ("string string", "int", lambda a, b: ValueCheck.compare_decimal(a, b)),
    "validate.value.is_charset": ("string int", "bool", lambda a, b: ValueCheck.is_charset(a, b)),
    "validate.value.is_date": ("string enum", "bool", lambda a, b: ValueCheck.is_date(a, b)),
    "validate.value.is_decimal": ("string int int", "bool", lambda a, b, c: ValueCheck.is_decimal(a, b, c)),
    "validate.value.is_email": ("string enum", "bool", lambda a, b: ValueCheck.is_email(a, b)),
    "validate.value.is_integer": ("string", "bool", lambda a: ValueCheck.is_integer(a)),
    "validate.value.is_postal": ("string enum", "bool", lambda a, b: ValueCheck.is_postal(a, b)),
    "validate.value.is_time": ("string enum", "bool", lambda a, b: ValueCheck.is_time(a, b)),
    "validate.value.is_year_month": ("string", "bool", lambda a: ValueCheck.is_year_month(a)),
    "validate.value.matches_mask": ("string string", "bool", lambda a, b: ValueCheck.matches_mask(a, b)),
}


class ValidateVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(19, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 2000)

    def test_値の形(self):
        self.assertTrue(ValueCheck.is_integer("-12"))
        self.assertFalse(ValueCheck.is_integer("１２"))
        self.assertTrue(ValueCheck.is_date("2026/12/11", 1))
        self.assertFalse(ValueCheck.is_date("2026-02-29", 0))
        self.assertTrue(ValueCheck.matches_mask("123-4567", "999-9999"))

    def test_検査の種類(self):
        self.assertEqual(0, RuleCheck.check_value("2026-02-28", "date", ["0"]))
        self.assertEqual(113, RuleCheck.check_value("2026-02-30", "date", ["0"]))
        self.assertEqual(101, RuleCheck.check_value(" ", "required", []))
        self.assertEqual(0, RuleCheck.check_value("", "int", []))

    def test_表の検査(self):
        got = TableCheck.check([["1", "abc"], ["", "2"]], [["1", "required"], ["2", "int"]], "")
        self.assertEqual([["1", "2", "111", "整数ではありません", "abc"], ["2", "1", "101", "必須項目が空です", ""]], got)
        self.assertEqual([["101", "必須項目が空です", "1"], ["111", "整数ではありません", "1"]], TableCheck.summary(got))

    def test_合計が64ビットを超えても答えが入れば照合する(self):
        rr = [["sumeq", "1", "2", "3"]]
        self.assertEqual([], TableCheck.check_rows([["1", "9223372036854775808", "-9223372036854775807"]], rr, ""))
        self.assertEqual("187", TableCheck.check_rows([["1", "10000000000000000000", "10000000000000000000"]], [["prodeq", "1", "2", "3"]], "")[0][2])
