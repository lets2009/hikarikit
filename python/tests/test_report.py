import unittest

from hikarikit.report import Break, Page, Format


from .vectors import check_wire

TABLES = ["report_break.tsv", "report_format.tsv", "report_page.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "report.break.insert_totals": ("table string", "table", lambda a, b: Break.insert_totals(a, b)),
    "report.break.break_levels": ("table string", "list:int", lambda a, b: Break.break_levels(a, b)),
    "report.break.running_total": ("table string", "list:string", lambda a, b: Break.running_total(a, b)),
    "report.page.breaks": ("list:string int string", "list:int", lambda a, b, c: Page.breaks(a, b, c)),
    "report.page.numbers": ("list:string int string", "list:int", lambda a, b, c: Page.numbers(a, b, c)),
    "report.page.carry": ("list:string list:int", "table", lambda a, b: Page.carry(a, b)),
    "report.format.blank_repeats": ("table string", "table", lambda a, b: Format.blank_repeats(a, b)),
    "report.format.display_width": ("string", "int", lambda a: Format.display_width(a)),
    "report.format.fit": ("string int enum enum", "string", lambda a, b, c, d: Format.fit(a, b, c, d)),
    "report.format.amount": ("string int enum bool bool", "string", lambda a, b, c, d, e: Format.amount(a, b, c, d, e)),
}


class ReportVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(10, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class ReportApiTest(unittest.TestCase):
    def test_小計と合計(self):
        rows = [["甲", "1"], ["甲", "2"], ["乙", "3"]]
        r = Break.insert_totals(rows, "keys=1;sum=2")
        self.assertEqual(["D", "D", "S1", "D", "S1", "G"], [x[0] for x in r])
        self.assertEqual("6", r[-1][2])

    def test_積み上げの途中が64ビットを超えても出力が入れば返す(self):
        m = "999999999999999"
        r = Break.insert_totals([["a", m]] * 9300 + [["a", "-" + m]] * 9300, "sum=2;detail=0")
        self.assertEqual([["G", "", "0"]], r)

    def test_表示(self):
        self.assertEqual(8, Format.display_width("ｱ日本ABC"))
        self.assertEqual("   -1,234", Format.amount("-1234", 9, 0, True, False))
