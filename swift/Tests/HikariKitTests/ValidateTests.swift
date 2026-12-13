import XCTest
@testable import HikariKit

// 正解表（validate_rule.tsv, validate_table.tsv, validate_value.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Validate.swift と同じ表（生成）。
final class ValidateTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waValidateFunctions(), ["validate_rule.tsv", "validate_table.tsv", "validate_value.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Validate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waValidateFunctions() -> [String: WAEntry] {
    return [
        "validate.rule.check_rules": waEntryX("table", "int") { a in .int(try ValidateRule.checkRules(a.t(0))) },
        "validate.rule.check_value": waEntryX("string string list:string", "int") { a in .int(try ValidateRule.checkValue(a.s(0), a.s(1), a.ls(2))) },
        "validate.rule.reasons": waEntryX("", "table") { a in .table(try ValidateRule.reasons()) },
        "validate.table.check": waEntryX("table table string", "table") { a in .table(try ValidateTable.check(a.t(0), a.t(1), a.s(2))) },
        "validate.table.check_ref": waEntryX("table list:string table list:string string", "table") { a in .table(try ValidateTable.checkRef(a.t(0), a.ls(1), a.t(2), a.ls(3), a.s(4))) },
        "validate.table.check_rows": waEntryX("table table string", "table") { a in .table(try ValidateTable.checkRows(a.t(0), a.t(1), a.s(2))) },
        "validate.table.check_sum": waEntryX("table table string", "table") { a in .table(try ValidateTable.checkSum(a.t(0), a.t(1), a.s(2))) },
        "validate.table.find_duplicates": waEntryX("table list:string string", "table") { a in .table(try ValidateTable.findDuplicates(a.t(0), a.ls(1), a.s(2))) },
        "validate.table.summary": waEntryX("table", "table") { a in .table(try ValidateTable.summary(a.t(0))) },
        "validate.value.compare_decimal": waEntryX("string string", "int") { a in .int(try ValidateValue.compareDecimal(a.s(0), a.s(1))) },
        "validate.value.is_charset": waEntryX("string int", "bool") { a in .bool(try ValidateValue.isCharset(a.s(0), a.i(1))) },
        "validate.value.is_date": waEntryX("string enum", "bool") { a in .bool(try ValidateValue.isDate(a.s(0), a.i(1))) },
        "validate.value.is_decimal": waEntryX("string int int", "bool") { a in .bool(try ValidateValue.isDecimal(a.s(0), a.i(1), a.i(2))) },
        "validate.value.is_email": waEntryX("string enum", "bool") { a in .bool(try ValidateValue.isEmail(a.s(0), a.i(1))) },
        "validate.value.is_integer": waEntryX("string", "bool") { a in .bool(try ValidateValue.isInteger(a.s(0))) },
        "validate.value.is_postal": waEntryX("string enum", "bool") { a in .bool(try ValidateValue.isPostal(a.s(0), a.i(1))) },
        "validate.value.is_time": waEntryX("string enum", "bool") { a in .bool(try ValidateValue.isTime(a.s(0), a.i(1))) },
        "validate.value.is_year_month": waEntryX("string", "bool") { a in .bool(try ValidateValue.isYearMonth(a.s(0))) },
        "validate.value.matches_mask": waEntryX("string string", "bool") { a in .bool(try ValidateValue.matchesMask(a.s(0), a.s(1))) },
    ]
}
