package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.validate.RuleCheck
import com.mileagetechno.hikarikit.validate.TableCheck
import com.mileagetechno.hikarikit.validate.ValueCheck

/** validate モジュール（hikarikit.validate）の関数。 */
object ValidateFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("validate.rule.check_rules", "table", "int") { a -> RuleCheck.checkRules(argTable(a, 0)) }
        r.add("validate.rule.check_value", "string string list:string", "int") { a -> RuleCheck.checkValue(argS(a, 0), argS(a, 1), argStrs(a, 2)) }
        r.add("validate.rule.reasons", "", "table") { _ -> RuleCheck.reasons() }
        r.add("validate.table.check", "table table string", "table") { a -> TableCheck.check(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("validate.table.check_ref", "table list:string table list:string string", "table") { a ->
            TableCheck.checkRef(argTable(a, 0), argStrs(a, 1), argTable(a, 2), argStrs(a, 3), argS(a, 4))
        }
        r.add("validate.table.check_rows", "table table string", "table") { a -> TableCheck.checkRows(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("validate.table.check_sum", "table table string", "table") { a -> TableCheck.checkSum(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("validate.table.find_duplicates", "table list:string string", "table") { a ->
            TableCheck.findDuplicates(argTable(a, 0), argStrs(a, 1), argS(a, 2))
        }
        r.add("validate.table.summary", "table", "table") { a -> TableCheck.summary(argTable(a, 0)) }
        r.add("validate.value.compare_decimal", "string string", "int") { a -> ValueCheck.compareDecimal(argS(a, 0), argS(a, 1)) }
        r.add("validate.value.is_charset", "string int", "bool") { a -> ValueCheck.isCharset(argS(a, 0), argI(a, 1)) }
        r.add("validate.value.is_date", "string enum", "bool") { a -> ValueCheck.isDate(argS(a, 0), argI(a, 1)) }
        r.add("validate.value.is_decimal", "string int int", "bool") { a -> ValueCheck.isDecimal(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("validate.value.is_email", "string enum", "bool") { a -> ValueCheck.isEmail(argS(a, 0), argI(a, 1)) }
        r.add("validate.value.is_integer", "string", "bool") { a -> ValueCheck.isInteger(argS(a, 0)) }
        r.add("validate.value.is_postal", "string enum", "bool") { a -> ValueCheck.isPostal(argS(a, 0), argI(a, 1)) }
        r.add("validate.value.is_time", "string enum", "bool") { a -> ValueCheck.isTime(argS(a, 0), argI(a, 1)) }
        r.add("validate.value.is_year_month", "string", "bool") { a -> ValueCheck.isYearMonth(argS(a, 0)) }
        r.add("validate.value.matches_mask", "string string", "bool") { a -> ValueCheck.matchesMask(argS(a, 0), argS(a, 1)) }
    }
}
