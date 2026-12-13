import XCTest
@testable import HikariKit

// 正解表（migrate_blank_bool.tsv, migrate_convert_table.tsv, migrate_convert_value.tsv, migrate_number.tsv, migrate_text.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Migrate.swift と同じ表（生成）。
final class MigrateTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waMigrateFunctions(), ["migrate_blank_bool.tsv", "migrate_convert_table.tsv", "migrate_convert_value.tsv", "migrate_number.tsv", "migrate_text.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Migrate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waMigrateFunctions() -> [String: WAEntry] {
    return [
        "migrate.convert.apply": waEntryX("table table string", "table") { a in .table(try MigrateConvert.apply(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.apply_column": waEntryX("table int string list:string string", "table") { a in .table(try MigrateConvert.applyColumn(a.t(0), a.i(1), a.s(2), a.ls(3), a.s(4))) },
        "migrate.convert.check_defs": waEntryX("table int", "int") { a in .int(try MigrateConvert.checkDefs(a.t(0), a.i(1))) },
        "migrate.convert.errors": waEntryX("table table string", "table") { a in .table(try MigrateConvert.errors(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.find_overflow": waEntryX("table table string", "table") { a in .table(try MigrateConvert.findOverflow(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.kinds": waEntryX("", "list:string") { a in .list((try MigrateConvert.kinds()).map { .string($0) }) },
        "migrate.convert.value": waEntryX("string string list:string", "string") { a in .string(try MigrateConvert.value(a.s(0), a.s(1), a.ls(2))) },
        "migrate.value.fit_decimal": waEntryX("string int int enum", "string") { a in .string(try MigrateValue.fitDecimal(a.s(0), a.i(1), a.i(2), a.i(3))) },
        "migrate.value.fit_int": waEntryX("string int bool", "string") { a in .string(try MigrateValue.fitInt(a.s(0), a.i(1), a.b(2))) },
        "migrate.value.fit_text": waEntryX("string int enum enum", "string") { a in .string(try MigrateValue.fitText(a.s(0), a.i(1), a.i(2), a.i(3))) },
        "migrate.value.is_blank": waEntryX("string", "bool") { a in .bool(try MigrateValue.isBlank(a.s(0))) },
        "migrate.value.length": waEntryX("string enum", "int") { a in .int(try MigrateValue.length(a.s(0), a.i(1))) },
        "migrate.value.pad": waEntryX("string int string enum", "string") { a in .string(try MigrateValue.pad(a.s(0), a.i(1), a.s(2), a.i(3))) },
        "migrate.value.parse_bool": waEntryX("string", "bool") { a in
            if let v = try MigrateValue.parseBool(a.s(0)) { return .bool(v) }
            return .null
        },
        "migrate.value.parse_number": waEntryX("string enum", "string") { a in .string(try MigrateValue.parseNumber(a.s(0), a.i(1))) },
        "migrate.value.set_scale": waEntryX("string int enum", "string") { a in .string(try MigrateValue.setScale(a.s(0), a.i(1), a.i(2))) },
        "migrate.value.split_part": waEntryX("string string int", "string") { a in .string(try MigrateValue.splitPart(a.s(0), a.s(1), a.i(2))) },
        "migrate.value.substr": waEntryX("string int int", "string") { a in .string(try MigrateValue.substr(a.s(0), a.i(1), a.i(2))) },
    ]
}
