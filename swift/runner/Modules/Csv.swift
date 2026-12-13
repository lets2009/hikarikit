#if HAS_CSV
import HikariKit

// Csv の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func csvFunctions() -> [String: Entry] {
    return [
        "csv.line.quote_field": entryX("string enum enum", "string") { a in .string(try CsvLine.quoteField(a.s(0), a.i(1), a.i(2))) },
        "csv.line.neutralize_formula": entryX("string bool", "string") { a in .string(try CsvLine.neutralizeFormula(a.s(0), a.b(1))) },
        "csv.line.parse_record": entryX("string enum", "table") { a in .table(try CsvLine.parseRecord(a.s(0), a.i(1))) },
        "csv.line.format_record": entryX("table enum enum", "string") { a in .string(try CsvLine.formatRecord(a.t(0), a.i(1), a.i(2))) },
        "csv.sheet.parse": entryX("string enum bool", "table") { a in .table(try CsvSheet.parse(a.s(0), a.i(1), a.b(2))) },
        "csv.sheet.format": entryX("table enum enum enum int", "string") { a in .string(try CsvSheet.format(a.t(0), a.i(1), a.i(2), a.i(3), a.i(4))) },
        "csv.sheet.detect_delimiter": entryX("string", "int") { a in .int(try CsvSheet.detectDelimiter(a.s(0))) },
        "csv.sheet.record_count": entryX("string enum", "long") { a in .int(try CsvSheet.recordCount(a.s(0), a.i(1))) },
        "csv.sheet.column_counts": entryX("string enum", "list:int") { a in .list((try CsvSheet.columnCounts(a.s(0), a.i(1))).map { .int($0) }) },
        "csv.sheet.check_columns": entryX("string enum long", "long") { a in .int(try CsvSheet.checkColumns(a.s(0), a.i(1), a.i(2))) },
        "csv.sheet.get_cell": entryX("string enum long long", "string") { a in
            if let v = try CsvSheet.getCell(a.s(0), a.i(1), a.i(2), a.i(3)) { return .string(v) }
            return .null
        },
        "csv.cell.column_to_number": entryX("string", "int") { a in .int(try CsvCell.columnToNumber(a.s(0))) },
        "csv.cell.number_to_column": entryX("long", "string") { a in .string(try CsvCell.numberToColumn(a.i(0))) },
        "csv.cell.parse_ref": entryX("string", "list:int") { a in .list((try CsvCell.parseRef(a.s(0))).map { .int($0) }) },
        "csv.cell.format_ref": entryX("long long enum", "string") { a in .string(try CsvCell.formatRef(a.i(0), a.i(1), a.i(2))) },
        "csv.cell.parse_range": entryX("string", "list:int") { a in .list((try CsvCell.parseRange(a.s(0))).map { .int($0) }) },
    ]
}
#endif
