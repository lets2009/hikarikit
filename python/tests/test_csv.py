import unittest

from hikarikit.csv import Cell, Line, Sheet

from .vectors import check_wire

TABLES = ["csv_line.tsv", "csv_sheet.tsv", "csv_cell.tsv"]

#: python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
FNS = {
        "csv.line.quote_field": ("string enum enum", "string", lambda a, b, c: Line.quote_field(a, b, c)),
        "csv.line.neutralize_formula": ("string bool", "string", lambda a, b: Line.neutralize_formula(a, b)),
        "csv.line.parse_record": ("string enum", "table", lambda a, b: Line.parse_record(a, b)),
        "csv.line.format_record": ("table enum enum", "string", lambda a, b, c: Line.format_record(a, b, c)),
        "csv.sheet.parse": ("string enum bool", "table", lambda a, b, c: Sheet.parse(a, b, c)),
        "csv.sheet.format": ("table enum enum enum int", "string", lambda a, b, c, d, e: Sheet.format(a, b, c, d, e)),
        "csv.sheet.detect_delimiter": ("string", "int", lambda a: Sheet.detect_delimiter(a)),
        "csv.sheet.record_count": ("string enum", "long", lambda a, b: Sheet.record_count(a, b)),
        "csv.sheet.column_counts": ("string enum", "list:int", lambda a, b: Sheet.column_counts(a, b)),
        "csv.sheet.check_columns": ("string enum long", "long", lambda a, b, c: Sheet.check_columns(a, b, c)),
        "csv.sheet.get_cell": ("string enum long long", "string", lambda a, b, c, d: Sheet.get_cell(a, b, c, d)),
        "csv.cell.column_to_number": ("string", "int", lambda a: Cell.column_to_number(a)),
        "csv.cell.number_to_column": ("long", "string", lambda a: Cell.number_to_column(a)),
        "csv.cell.parse_ref": ("string", "list:int", lambda a: Cell.parse_ref(a)),
        "csv.cell.format_ref": ("long long enum", "string", lambda a, b, c: Cell.format_ref(a, b, c)),
        "csv.cell.parse_range": ("string", "list:int", lambda a: Cell.parse_range(a)),
}


class CsvVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(16, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 500)

    def test_API_の例(self):
        self.assertEqual('"a,b",c', Line.format_record([["a,b", "c"]], 0, 0))
        self.assertEqual([["a", "b\"c"], ["d", "e"]], Sheet.parse('a,"b""c"\r\nd,e', 0, False))
        self.assertEqual("XFD", Cell.number_to_column(16384))
        self.assertEqual([2, 2], Cell.parse_ref("$B$2"))
        self.assertEqual([1, 1, 3, 3], Cell.parse_range("C3:A1"))
