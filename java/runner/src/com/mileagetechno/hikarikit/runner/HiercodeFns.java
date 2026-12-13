package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;
import static com.mileagetechno.hikarikit.runner.Args.strs;

import com.mileagetechno.hikarikit.hiercode.HierCode;

/** hiercode モジュール（hikarikit.hiercode）の関数。python/runner/runner.py の表と同じ。 */
public final class HiercodeFns {
    private HiercodeFns() {
    }

    public static void register(Reg r) {
        r.add("hiercode.code.validate", "string string", "bool", a -> HierCode.validate(s(a, 0), s(a, 1)));
        r.add("hiercode.code.level", "string string", "int", a -> HierCode.level(s(a, 0), s(a, 1)));
        r.add("hiercode.code.segments", "string string", "list:string", a -> HierCode.segments(s(a, 0), s(a, 1)));
        r.add("hiercode.code.join", "list:string string", "string", a -> HierCode.join(strs(a, 0), s(a, 1)));
        r.add("hiercode.code.parent", "string string", "string", a -> HierCode.parent(s(a, 0), s(a, 1)));
        r.add("hiercode.code.ancestors", "string string", "list:string", a -> HierCode.ancestors(s(a, 0), s(a, 1)));
        r.add("hiercode.code.is_ancestor", "string string string", "bool", a -> HierCode.isAncestor(s(a, 0), s(a, 1), s(a, 2)));
        r.add("hiercode.code.sort", "list:string string", "list:string", a -> HierCode.sort(strs(a, 0), s(a, 1)));
        r.add("hiercode.code.to_table", "list:string string", "table", a -> HierCode.toTable(strs(a, 0), s(a, 1)));
        r.add("hiercode.code.from_table", "table string", "table", a -> HierCode.fromTable(table(a, 0), s(a, 1)));
        r.add("hiercode.code.next_sibling", "list:string string string enum", "string",
                a -> HierCode.nextSibling(strs(a, 0), s(a, 1), s(a, 2), i(a, 3)));
    }
}
