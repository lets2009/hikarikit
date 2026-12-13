package hkcsv

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"csv.line.quote_field":        fn("string enum enum", "string", func(a A) (any, error) { return LineQuoteField(a.S(0), a.I(1), a.I(2)) }),
	"csv.line.neutralize_formula": fn("string bool", "string", func(a A) (any, error) { return LineNeutralizeFormula(a.S(0), a.B(1)) }),
	"csv.line.parse_record":       fn("string enum", "table", func(a A) (any, error) { return LineParseRecord(a.S(0), a.I(1)) }),
	"csv.line.format_record":      fn("table enum enum", "string", func(a A) (any, error) { return LineFormatRecord(a.T(0), a.I(1), a.I(2)) }),
	"csv.sheet.parse":             fn("string enum bool", "table", func(a A) (any, error) { return SheetParse(a.S(0), a.I(1), a.B(2)) }),
	"csv.sheet.format": fn("table enum enum enum int", "string", func(a A) (any, error) {
		return SheetFormat(a.T(0), a.I(1), a.I(2), a.I(3), a.I(4))
	}),
	"csv.sheet.detect_delimiter": fn("string", "int", func(a A) (any, error) { return SheetDetectDelimiter(a.S(0)) }),
	"csv.sheet.record_count":     fn("string enum", "long", func(a A) (any, error) { return SheetRecordCount(a.S(0), a.I(1)) }),
	"csv.sheet.column_counts":    fn("string enum", "list:int", func(a A) (any, error) { return SheetColumnCounts(a.S(0), a.I(1)) }),
	"csv.sheet.check_columns":    fn("string enum long", "long", func(a A) (any, error) { return SheetCheckColumns(a.S(0), a.I(1), a.L(2)) }),
	"csv.sheet.get_cell": fn("string enum long long", "string", func(a A) (any, error) {
		s, ok, err := SheetGetCell(a.S(0), a.I(1), a.L(2), a.L(3))
		if !ok {
			return nil, err
		}
		return s, err
	}),
	"csv.cell.column_to_number": fn("string", "int", func(a A) (any, error) { return CellColumnToNumber(a.S(0)) }),
	"csv.cell.number_to_column": fn("long", "string", func(a A) (any, error) { return CellNumberToColumn(a.L(0)) }),
	"csv.cell.parse_ref":        fn("string", "list:int", func(a A) (any, error) { return CellParseRef(a.S(0)) }),
	"csv.cell.format_ref":       fn("long long enum", "string", func(a A) (any, error) { return CellFormatRef(a.L(0), a.L(1), a.I(2)) }),
	"csv.cell.parse_range":      fn("string", "list:int", func(a A) (any, error) { return CellParseRange(a.S(0)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 16 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, []string{"csv_line.tsv", "csv_sheet.tsv", "csv_cell.tsv"}, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
