package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.migrate.MigrateConvert
import com.mileagetechno.hikarikit.migrate.MigrateValue

/** migrate モジュール（hikarikit.migrate）の関数。 */
object MigrateFns {
    @JvmStatic
    fun register(r: Reg) {
        r.addErrMap { e -> if (e is HikariKitDateException) "!" + e.kind.name else null }
        r.add("migrate.convert.apply", "table table string", "table") { a -> MigrateConvert.apply(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("migrate.convert.apply_column", "table int string list:string string", "table") { a ->
            MigrateConvert.applyColumn(argTable(a, 0), argI(a, 1), argS(a, 2), argStrs(a, 3), argS(a, 4))
        }
        r.add("migrate.convert.check_defs", "table int", "int") { a -> MigrateConvert.checkDefs(argTable(a, 0), argI(a, 1)) }
        r.add("migrate.convert.errors", "table table string", "table") { a -> MigrateConvert.errors(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("migrate.convert.find_overflow", "table table string", "table") { a ->
            MigrateConvert.findOverflow(argTable(a, 0), argTable(a, 1), argS(a, 2))
        }
        r.add("migrate.convert.kinds", "", "list:string") { _ -> MigrateConvert.kinds() }
        r.add("migrate.convert.value", "string string list:string", "string") { a -> MigrateConvert.value(argS(a, 0), argS(a, 1), argStrs(a, 2)) }
        r.add("migrate.value.fit_decimal", "string int int enum", "string") { a ->
            MigrateValue.fitDecimal(argS(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("migrate.value.fit_int", "string int bool", "string") { a -> MigrateValue.fitInt(argS(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("migrate.value.fit_text", "string int enum enum", "string") { a ->
            MigrateValue.fitText(argS(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("migrate.value.is_blank", "string", "bool") { a -> MigrateValue.isBlank(argS(a, 0)) }
        r.add("migrate.value.length", "string enum", "int") { a -> MigrateValue.length(argS(a, 0), argI(a, 1)) }
        r.add("migrate.value.pad", "string int string enum", "string") { a -> MigrateValue.pad(argS(a, 0), argI(a, 1), argS(a, 2), argI(a, 3)) }
        r.add("migrate.value.parse_bool", "string", "bool") { a -> MigrateValue.parseBool(argS(a, 0)) }
        r.add("migrate.value.parse_number", "string enum", "string") { a -> MigrateValue.parseNumber(argS(a, 0), argI(a, 1)) }
        r.add("migrate.value.set_scale", "string int enum", "string") { a -> MigrateValue.setScale(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("migrate.value.split_part", "string string int", "string") { a -> MigrateValue.splitPart(argS(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("migrate.value.substr", "string int int", "string") { a -> MigrateValue.substr(argS(a, 0), argI(a, 1), argI(a, 2)) }
    }
}
