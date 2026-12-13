#if HAS_VALIDATE
import HikariKit

// Validate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func validateFunctions() -> [String: Entry] {
    return [
        "validate.rule.check_rules": entryX("table", "int") { a in .int(try ValidateRule.checkRules(a.t(0))) },
        "validate.rule.check_value": entryX("string string list:string", "int") { a in .int(try ValidateRule.checkValue(a.s(0), a.s(1), a.ls(2))) },
        "validate.rule.reasons": entryX("", "table") { a in .table(try ValidateRule.reasons()) },
        "validate.table.check": entryX("table table string", "table") { a in .table(try ValidateTable.check(a.t(0), a.t(1), a.s(2))) },
        "validate.table.check_ref": entryX("table list:string table list:string string", "table") { a in .table(try ValidateTable.checkRef(a.t(0), a.ls(1), a.t(2), a.ls(3), a.s(4))) },
        "validate.table.check_rows": entryX("table table string", "table") { a in .table(try ValidateTable.checkRows(a.t(0), a.t(1), a.s(2))) },
        "validate.table.check_sum": entryX("table table string", "table") { a in .table(try ValidateTable.checkSum(a.t(0), a.t(1), a.s(2))) },
        "validate.table.find_duplicates": entryX("table list:string string", "table") { a in .table(try ValidateTable.findDuplicates(a.t(0), a.ls(1), a.s(2))) },
        "validate.table.summary": entryX("table", "table") { a in .table(try ValidateTable.summary(a.t(0))) },
        "validate.value.compare_decimal": entryX("string string", "int") { a in .int(try ValidateValue.compareDecimal(a.s(0), a.s(1))) },
        "validate.value.is_charset": entryX("string int", "bool") { a in .bool(try ValidateValue.isCharset(a.s(0), a.i(1))) },
        "validate.value.is_date": entryX("string enum", "bool") { a in .bool(try ValidateValue.isDate(a.s(0), a.i(1))) },
        "validate.value.is_decimal": entryX("string int int", "bool") { a in .bool(try ValidateValue.isDecimal(a.s(0), a.i(1), a.i(2))) },
        "validate.value.is_email": entryX("string enum", "bool") { a in .bool(try ValidateValue.isEmail(a.s(0), a.i(1))) },
        "validate.value.is_integer": entryX("string", "bool") { a in .bool(try ValidateValue.isInteger(a.s(0))) },
        "validate.value.is_postal": entryX("string enum", "bool") { a in .bool(try ValidateValue.isPostal(a.s(0), a.i(1))) },
        "validate.value.is_time": entryX("string enum", "bool") { a in .bool(try ValidateValue.isTime(a.s(0), a.i(1))) },
        "validate.value.is_year_month": entryX("string", "bool") { a in .bool(try ValidateValue.isYearMonth(a.s(0))) },
        "validate.value.matches_mask": entryX("string string", "bool") { a in .bool(try ValidateValue.matchesMask(a.s(0), a.s(1))) },
    ]
}
#endif
