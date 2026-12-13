package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.migrate.MigrateConvert;
import com.mileagetechno.hikarikit.migrate.MigrateValue;
import java.util.ArrayList;
import java.util.List;

/** migrate モジュール（hikarikit.migrate）の関数。 */
public final class MigrateFns {
    private MigrateFns() {
    }

    /** list:string の引数を文字列の並びにする。 */
    static List<String> strs(Object[] a, int k) {
        List<String> out = new ArrayList<String>();
        for (Object o : (List<?>) a[k]) {
            out.add((String) o);
        }
        return out;
    }

    /** 文字列の並びを list:string の戻り値にする。 */
    static List<Object> list(List<String> l) {
        return new ArrayList<Object>(l);
    }

    public static void register(Reg r) {
        r.addErrMap(e -> e instanceof HikariKitDateException ? "!" + ((HikariKitDateException) e).getKind().name() : null);
        r.add("migrate.convert.apply", "table table string", "table", a -> MigrateConvert.apply(table(a, 0), table(a, 1), s(a, 2)));
        r.add("migrate.convert.apply_column", "table int string list:string string", "table",
                a -> MigrateConvert.applyColumn(table(a, 0), i(a, 1), s(a, 2), strs(a, 3), s(a, 4)));
        r.add("migrate.convert.check_defs", "table int", "int", a -> MigrateConvert.checkDefs(table(a, 0), i(a, 1)));
        r.add("migrate.convert.errors", "table table string", "table", a -> MigrateConvert.errors(table(a, 0), table(a, 1), s(a, 2)));
        r.add("migrate.convert.find_overflow", "table table string", "table",
                a -> MigrateConvert.findOverflow(table(a, 0), table(a, 1), s(a, 2)));
        r.add("migrate.convert.kinds", "", "list:string", a -> list(MigrateConvert.kinds()));
        r.add("migrate.convert.value", "string string list:string", "string", a -> MigrateConvert.value(s(a, 0), s(a, 1), strs(a, 2)));
        r.add("migrate.value.fit_decimal", "string int int enum", "string", a -> MigrateValue.fitDecimal(s(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("migrate.value.fit_int", "string int bool", "string", a -> MigrateValue.fitInt(s(a, 0), i(a, 1), b(a, 2)));
        r.add("migrate.value.fit_text", "string int enum enum", "string", a -> MigrateValue.fitText(s(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("migrate.value.is_blank", "string", "bool", a -> MigrateValue.isBlank(s(a, 0)));
        r.add("migrate.value.length", "string enum", "int", a -> MigrateValue.length(s(a, 0), i(a, 1)));
        r.add("migrate.value.pad", "string int string enum", "string", a -> MigrateValue.pad(s(a, 0), i(a, 1), s(a, 2), i(a, 3)));
        r.add("migrate.value.parse_bool", "string", "bool", a -> MigrateValue.parseBool(s(a, 0)));
        r.add("migrate.value.parse_number", "string enum", "string", a -> MigrateValue.parseNumber(s(a, 0), i(a, 1)));
        r.add("migrate.value.set_scale", "string int enum", "string", a -> MigrateValue.setScale(s(a, 0), i(a, 1), i(a, 2)));
        r.add("migrate.value.split_part", "string string int", "string", a -> MigrateValue.splitPart(s(a, 0), s(a, 1), i(a, 2)));
        r.add("migrate.value.substr", "string int int", "string", a -> MigrateValue.substr(s(a, 0), i(a, 1), i(a, 2)));
    }
}
