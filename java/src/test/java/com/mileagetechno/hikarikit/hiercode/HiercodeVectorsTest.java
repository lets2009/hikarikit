package com.mileagetechno.hikarikit.hiercode;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.table;
import static com.mileagetechno.hikarikit.WireVectors.strs;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Test;

/** hiercode モジュールのテスト（全言語共通の正解表 hiercode_basic.tsv hiercode_convert.tsv を、全関数・全件で照合）。表は実行役（HiercodeFns）と同じ形。 */
class HiercodeVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("hiercode.code.validate", def("string string", "bool", a -> HierCode.validate(s(a, 0), s(a, 1))));
        f.put("hiercode.code.level", def("string string", "int", a -> HierCode.level(s(a, 0), s(a, 1))));
        f.put("hiercode.code.segments", def("string string", "list:string", a -> HierCode.segments(s(a, 0), s(a, 1))));
        f.put("hiercode.code.join", def("list:string string", "string", a -> HierCode.join(strs(a, 0), s(a, 1))));
        f.put("hiercode.code.parent", def("string string", "string", a -> HierCode.parent(s(a, 0), s(a, 1))));
        f.put("hiercode.code.ancestors", def("string string", "list:string", a -> HierCode.ancestors(s(a, 0), s(a, 1))));
        f.put("hiercode.code.is_ancestor", def("string string string", "bool", a -> HierCode.isAncestor(s(a, 0), s(a, 1), s(a, 2))));
        f.put("hiercode.code.sort", def("list:string string", "list:string", a -> HierCode.sort(strs(a, 0), s(a, 1))));
        f.put("hiercode.code.to_table", def("list:string string", "table", a -> HierCode.toTable(strs(a, 0), s(a, 1))));
        f.put("hiercode.code.from_table", def("table string", "table", a -> HierCode.fromTable(table(a, 0), s(a, 1))));
        f.put("hiercode.code.next_sibling", def("list:string string string enum", "string",
                a -> HierCode.nextSibling(strs(a, 0), s(a, 1), s(a, 2), i(a, 3))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(11, f.size());
        int n = check(f, "hiercode_basic.tsv", "hiercode_convert.tsv");
        assertTrue(n >= 1365, "照合した件数: " + n);
    }
}
