import XCTest
@testable import HikariKit

// 正解表（csv_cell.tsv, csv_line.tsv, csv_sheet.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Csv.swift と同じ表（生成）。
final class CsvTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waCsvFunctions(), ["csv_cell.tsv", "csv_line.tsv", "csv_sheet.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Csv の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waCsvFunctions() -> [String: WAEntry] {
    return [
        "csv.line.quote_field": waEntryX("string enum enum", "string") { a in .string(try CsvLine.quoteField(a.s(0), a.i(1), a.i(2))) },
        "csv.line.neutralize_formula": waEntryX("string bool", "string") { a in .string(try CsvLine.neutralizeFormula(a.s(0), a.b(1))) },
        "csv.line.parse_record": waEntryX("string enum", "table") { a in .table(try CsvLine.parseRecord(a.s(0), a.i(1))) },
        "csv.line.format_record": waEntryX("table enum enum", "string") { a in .string(try CsvLine.formatRecord(a.t(0), a.i(1), a.i(2))) },
        "csv.sheet.parse": waEntryX("string enum bool", "table") { a in .table(try CsvSheet.parse(a.s(0), a.i(1), a.b(2))) },
        "csv.sheet.format": waEntryX("table enum enum enum int", "string") { a in .string(try CsvSheet.format(a.t(0), a.i(1), a.i(2), a.i(3), a.i(4))) },
        "csv.sheet.detect_delimiter": waEntryX("string", "int") { a in .int(try CsvSheet.detectDelimiter(a.s(0))) },
        "csv.sheet.record_count": waEntryX("string enum", "long") { a in .int(try CsvSheet.recordCount(a.s(0), a.i(1))) },
        "csv.sheet.column_counts": waEntryX("string enum", "list:int") { a in .list((try CsvSheet.columnCounts(a.s(0), a.i(1))).map { .int($0) }) },
        "csv.sheet.check_columns": waEntryX("string enum long", "long") { a in .int(try CsvSheet.checkColumns(a.s(0), a.i(1), a.i(2))) },
        "csv.sheet.get_cell": waEntryX("string enum long long", "string") { a in
            if let v = try CsvSheet.getCell(a.s(0), a.i(1), a.i(2), a.i(3)) { return .string(v) }
            return .null
        },
        "csv.cell.column_to_number": waEntryX("string", "int") { a in .int(try CsvCell.columnToNumber(a.s(0))) },
        "csv.cell.number_to_column": waEntryX("long", "string") { a in .string(try CsvCell.numberToColumn(a.i(0))) },
        "csv.cell.parse_ref": waEntryX("string", "list:int") { a in .list((try CsvCell.parseRef(a.s(0))).map { .int($0) }) },
        "csv.cell.format_ref": waEntryX("long long enum", "string") { a in .string(try CsvCell.formatRef(a.i(0), a.i(1), a.i(2))) },
        "csv.cell.parse_range": waEntryX("string", "list:int") { a in .list((try CsvCell.parseRange(a.s(0))).map { .int($0) }) },
    ]
}
