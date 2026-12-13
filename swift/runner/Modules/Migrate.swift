#if HAS_MIGRATE
import HikariKit

// Migrate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func migrateFunctions() -> [String: Entry] {
    return [
        "migrate.convert.apply": entryX("table table string", "table") { a in .table(try MigrateConvert.apply(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.apply_column": entryX("table int string list:string string", "table") { a in .table(try MigrateConvert.applyColumn(a.t(0), a.i(1), a.s(2), a.ls(3), a.s(4))) },
        "migrate.convert.check_defs": entryX("table int", "int") { a in .int(try MigrateConvert.checkDefs(a.t(0), a.i(1))) },
        "migrate.convert.errors": entryX("table table string", "table") { a in .table(try MigrateConvert.errors(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.find_overflow": entryX("table table string", "table") { a in .table(try MigrateConvert.findOverflow(a.t(0), a.t(1), a.s(2))) },
        "migrate.convert.kinds": entryX("", "list:string") { a in .list((try MigrateConvert.kinds()).map { .string($0) }) },
        "migrate.convert.value": entryX("string string list:string", "string") { a in .string(try MigrateConvert.value(a.s(0), a.s(1), a.ls(2))) },
        "migrate.value.fit_decimal": entryX("string int int enum", "string") { a in .string(try MigrateValue.fitDecimal(a.s(0), a.i(1), a.i(2), a.i(3))) },
        "migrate.value.fit_int": entryX("string int bool", "string") { a in .string(try MigrateValue.fitInt(a.s(0), a.i(1), a.b(2))) },
        "migrate.value.fit_text": entryX("string int enum enum", "string") { a in .string(try MigrateValue.fitText(a.s(0), a.i(1), a.i(2), a.i(3))) },
        "migrate.value.is_blank": entryX("string", "bool") { a in .bool(try MigrateValue.isBlank(a.s(0))) },
        "migrate.value.length": entryX("string enum", "int") { a in .int(try MigrateValue.length(a.s(0), a.i(1))) },
        "migrate.value.pad": entryX("string int string enum", "string") { a in .string(try MigrateValue.pad(a.s(0), a.i(1), a.s(2), a.i(3))) },
        "migrate.value.parse_bool": entryX("string", "bool") { a in
            if let v = try MigrateValue.parseBool(a.s(0)) { return .bool(v) }
            return .null
        },
        "migrate.value.parse_number": entryX("string enum", "string") { a in .string(try MigrateValue.parseNumber(a.s(0), a.i(1))) },
        "migrate.value.set_scale": entryX("string int enum", "string") { a in .string(try MigrateValue.setScale(a.s(0), a.i(1), a.i(2))) },
        "migrate.value.split_part": entryX("string string int", "string") { a in .string(try MigrateValue.splitPart(a.s(0), a.s(1), a.i(2))) },
        "migrate.value.substr": entryX("string int int", "string") { a in .string(try MigrateValue.substr(a.s(0), a.i(1), a.i(2))) },
    ]
}
#endif
