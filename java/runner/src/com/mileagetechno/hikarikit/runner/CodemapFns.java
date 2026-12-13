package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.MigrateFns.list;
import static com.mileagetechno.hikarikit.runner.MigrateFns.strs;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.codemap.CodeMap;

/** codemap モジュール（hikarikit.codemap）の関数。 */
public final class CodemapFns {
    private CodemapFns() {
    }

    public static void register(Reg r) {
        r.add("codemap.map.apply", "string table string", "string", a -> CodeMap.apply(s(a, 0), table(a, 1), s(a, 2)));
        r.add("codemap.map.apply_all", "list:string table string", "list:string",
                a -> list(CodeMap.applyAll(strs(a, 0), table(a, 1), s(a, 2))));
        r.add("codemap.map.apply_column", "table int table string", "table",
                a -> CodeMap.applyColumn(table(a, 0), i(a, 1), table(a, 2), s(a, 3)));
        r.add("codemap.map.check", "table string", "table", a -> CodeMap.check(table(a, 0), s(a, 1)));
        r.add("codemap.map.compose", "table table string", "table", a -> CodeMap.compose(table(a, 0), table(a, 1), s(a, 2)));
        r.add("codemap.map.find_cycles", "table string", "table", a -> CodeMap.findCycles(table(a, 0), s(a, 1)));
        r.add("codemap.map.invert", "table string", "table", a -> CodeMap.invert(table(a, 0), s(a, 1)));
        r.add("codemap.map.many_to_one", "table string", "table", a -> CodeMap.manyToOne(table(a, 0), s(a, 1)));
        r.add("codemap.map.normalize_key", "string int", "string", a -> CodeMap.normalizeKey(s(a, 0), i(a, 1)));
        r.add("codemap.map.one_to_many", "table string", "table", a -> CodeMap.oneToMany(table(a, 0), s(a, 1)));
        r.add("codemap.map.unmapped", "list:string table string", "list:string",
                a -> list(CodeMap.unmapped(strs(a, 0), table(a, 1), s(a, 2))));
        r.add("codemap.map.unused", "list:string table string", "list:string",
                a -> list(CodeMap.unused(strs(a, 0), table(a, 1), s(a, 2))));
    }
}
