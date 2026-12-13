//go:build hikarikitrunner

package main

import (
	c "mileage-techno.com/hikarikit/csv"
)

// CSV・TSV モジュール（csv）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("csv.line.quote_field", "string enum enum", "string", func(a args) (any, error) { return c.LineQuoteField(a.s(0), a.i(1), a.i(2)) })
	addX("csv.line.neutralize_formula", "string bool", "string", func(a args) (any, error) { return c.LineNeutralizeFormula(a.s(0), a.b(1)) })
	addX("csv.line.parse_record", "string enum", "table", func(a args) (any, error) { return c.LineParseRecord(a.s(0), a.i(1)) })
	addX("csv.line.format_record", "table enum enum", "string", func(a args) (any, error) { return c.LineFormatRecord(a.t(0), a.i(1), a.i(2)) })
	addX("csv.sheet.parse", "string enum bool", "table", func(a args) (any, error) { return c.SheetParse(a.s(0), a.i(1), a.b(2)) })
	addX("csv.sheet.detect_delimiter", "string", "int", func(a args) (any, error) { return c.SheetDetectDelimiter(a.s(0)) })
	addX("csv.sheet.record_count", "string enum", "long", func(a args) (any, error) { return c.SheetRecordCount(a.s(0), a.i(1)) })
	addX("csv.sheet.column_counts", "string enum", "list:int", func(a args) (any, error) { return c.SheetColumnCounts(a.s(0), a.i(1)) })
	addX("csv.sheet.check_columns", "string enum long", "long", func(a args) (any, error) { return c.SheetCheckColumns(a.s(0), a.i(1), a.l(2)) })
	addX("csv.cell.column_to_number", "string", "int", func(a args) (any, error) { return c.CellColumnToNumber(a.s(0)) })
	addX("csv.cell.number_to_column", "long", "string", func(a args) (any, error) { return c.CellNumberToColumn(a.l(0)) })
	addX("csv.cell.parse_ref", "string", "list:int", func(a args) (any, error) { return c.CellParseRef(a.s(0)) })
	addX("csv.cell.format_ref", "long long enum", "string", func(a args) (any, error) { return c.CellFormatRef(a.l(0), a.l(1), a.i(2)) })
	addX("csv.cell.parse_range", "string", "list:int", func(a args) (any, error) { return c.CellParseRange(a.s(0)) })
	addX("csv.sheet.format", "table enum enum enum int", "string", func(a args) (any, error) {
		return c.SheetFormat(a.t(0), a.i(1), a.i(2), a.i(3), a.i(4))
	})
	addX("csv.sheet.get_cell", "string enum long long", "string", func(a args) (any, error) {
		s, ok, err := c.SheetGetCell(a.s(0), a.i(1), a.l(2), a.l(3))
		if !ok {
			return nil, err
		}
		return s, err
	})
}
