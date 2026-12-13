package com.mileagetechno.hikarikit.report;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.b;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.table;
import static com.mileagetechno.hikarikit.WireVectors.strs;
import static com.mileagetechno.hikarikit.WireVectors.ints;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Test;

/** report モジュールのテスト（全言語共通の正解表 report_break.tsv report_format.tsv report_page.tsv を、全関数・全件で照合）。表は実行役（ReportFns）と同じ形。 */
class ReportVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("report.break.insert_totals", def("table string", "table", a -> Break.insertTotals(table(a, 0), s(a, 1))));
        f.put("report.break.break_levels", def("table string", "list:int", a -> Break.breakLevels(table(a, 0), s(a, 1))));
        f.put("report.break.running_total", def("table string", "list:string", a -> Break.runningTotal(table(a, 0), s(a, 1))));
        f.put("report.page.breaks", def("list:string int string", "list:int", a -> Page.breaks(strs(a, 0), i(a, 1), s(a, 2))));
        f.put("report.page.numbers", def("list:string int string", "list:int", a -> Page.numbers(strs(a, 0), i(a, 1), s(a, 2))));
        f.put("report.page.carry", def("list:string list:int", "table", a -> Page.carry(strs(a, 0), ints(a, 1))));
        f.put("report.format.blank_repeats", def("table string", "table", a -> Format.blankRepeats(table(a, 0), s(a, 1))));
        f.put("report.format.display_width", def("string", "int", a -> Format.displayWidth(s(a, 0))));
        f.put("report.format.fit", def("string int enum enum", "string", a -> Format.fit(s(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        f.put("report.format.amount", def("string int enum bool bool", "string",
                a -> Format.amount(s(a, 0), i(a, 1), i(a, 2), b(a, 3), b(a, 4))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(10, f.size());
        int n = check(f, "report_break.tsv", "report_format.tsv", "report_page.tsv");
        assertTrue(n >= 1417, "照合した件数: " + n);
    }
}
