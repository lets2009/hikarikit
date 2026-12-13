package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.MigrateFns.strs;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.validate.RuleCheck;
import com.mileagetechno.hikarikit.validate.TableCheck;
import com.mileagetechno.hikarikit.validate.ValueCheck;

/** validate モジュール（hikarikit.validate）の関数。 */
public final class ValidateFns {
    private ValidateFns() {
    }

    public static void register(Reg r) {
        r.add("validate.rule.check_rules", "table", "int", a -> RuleCheck.checkRules(table(a, 0)));
        r.add("validate.rule.check_value", "string string list:string", "int", a -> RuleCheck.checkValue(s(a, 0), s(a, 1), strs(a, 2)));
        r.add("validate.rule.reasons", "", "table", a -> RuleCheck.reasons());
        r.add("validate.table.check", "table table string", "table", a -> TableCheck.check(table(a, 0), table(a, 1), s(a, 2)));
        r.add("validate.table.check_ref", "table list:string table list:string string", "table",
                a -> TableCheck.checkRef(table(a, 0), strs(a, 1), table(a, 2), strs(a, 3), s(a, 4)));
        r.add("validate.table.check_rows", "table table string", "table", a -> TableCheck.checkRows(table(a, 0), table(a, 1), s(a, 2)));
        r.add("validate.table.check_sum", "table table string", "table", a -> TableCheck.checkSum(table(a, 0), table(a, 1), s(a, 2)));
        r.add("validate.table.find_duplicates", "table list:string string", "table",
                a -> TableCheck.findDuplicates(table(a, 0), strs(a, 1), s(a, 2)));
        r.add("validate.table.summary", "table", "table", a -> TableCheck.summary(table(a, 0)));
        r.add("validate.value.compare_decimal", "string string", "int", a -> ValueCheck.compareDecimal(s(a, 0), s(a, 1)));
        r.add("validate.value.is_charset", "string int", "bool", a -> ValueCheck.isCharset(s(a, 0), i(a, 1)));
        r.add("validate.value.is_date", "string enum", "bool", a -> ValueCheck.isDate(s(a, 0), i(a, 1)));
        r.add("validate.value.is_decimal", "string int int", "bool", a -> ValueCheck.isDecimal(s(a, 0), i(a, 1), i(a, 2)));
        r.add("validate.value.is_email", "string enum", "bool", a -> ValueCheck.isEmail(s(a, 0), i(a, 1)));
        r.add("validate.value.is_integer", "string", "bool", a -> ValueCheck.isInteger(s(a, 0)));
        r.add("validate.value.is_postal", "string enum", "bool", a -> ValueCheck.isPostal(s(a, 0), i(a, 1)));
        r.add("validate.value.is_time", "string enum", "bool", a -> ValueCheck.isTime(s(a, 0), i(a, 1)));
        r.add("validate.value.is_year_month", "string", "bool", a -> ValueCheck.isYearMonth(s(a, 0)));
        r.add("validate.value.matches_mask", "string string", "bool", a -> ValueCheck.matchesMask(s(a, 0), s(a, 1)));
    }
}
