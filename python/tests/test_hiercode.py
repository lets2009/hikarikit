import unittest

from hikarikit.hiercode import HierCode

from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["hiercode_basic.tsv", "hiercode_convert.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "hiercode.code.validate": ("string string", "bool", lambda a, b: HierCode.validate(a, b)),
    "hiercode.code.level": ("string string", "int", lambda a, b: HierCode.level(a, b)),
    "hiercode.code.segments": ("string string", "list:string", lambda a, b: HierCode.segments(a, b)),
    "hiercode.code.join": ("list:string string", "string", lambda a, b: HierCode.join(a, b)),
    "hiercode.code.parent": ("string string", "string", lambda a, b: HierCode.parent(a, b)),
    "hiercode.code.ancestors": ("string string", "list:string", lambda a, b: HierCode.ancestors(a, b)),
    "hiercode.code.is_ancestor": ("string string string", "bool", lambda a, b, c: HierCode.is_ancestor(a, b, c)),
    "hiercode.code.sort": ("list:string string", "list:string", lambda a, b: HierCode.sort(a, b)),
    "hiercode.code.to_table": ("list:string string", "table", lambda a, b: HierCode.to_table(a, b)),
    "hiercode.code.from_table": ("table string", "table", lambda a, b: HierCode.from_table(a, b)),
    "hiercode.code.next_sibling": ("list:string string string enum", "string", lambda a, b, c, d: HierCode.next_sibling(a, b, c, d)),
}


class HiercodeVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(11, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class HierCodeApiTest(unittest.TestCase):
    SPEC = "widths=2,2,3;sep=-"

    def test_分解と結合(self):
        self.assertEqual(["01", "02", "003"], HierCode.segments("01-02-003", self.SPEC))
        self.assertEqual("01-02-003", HierCode.join(["01", "02", "003"], self.SPEC))
        self.assertEqual("01-02", HierCode.parent("01-02-003", self.SPEC))
        self.assertIsNone(HierCode.parent("01", self.SPEC))

    def test_次の枝番(self):
        self.assertEqual("01-03", HierCode.next_sibling(["01", "01-01", "01-02"], "01", self.SPEC, 0))

    def test_定義の誤りは場所つき(self):
        with self.assertRaises(HikariKitError) as cm:
            HierCode.level("01", "widths=2,2;pad=2")
        self.assertEqual("!INVALID@pad", cm.exception.code)
