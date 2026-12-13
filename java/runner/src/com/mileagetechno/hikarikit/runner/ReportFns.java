package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;
import static com.mileagetechno.hikarikit.runner.Args.strs;
import static com.mileagetechno.hikarikit.runner.Args.ints;

import com.mileagetechno.hikarikit.report.Break;
import com.mileagetechno.hikarikit.report.Format;
import com.mileagetechno.hikarikit.report.Page;

/** report モジュール（hikarikit.report）の関数。python/runner/runner.py の表と同じ。 */
public final class ReportFns {
    private ReportFns() {
    }

    public static void register(Reg r) {
        r.add("report.break.insert_totals", "table string", "table", a -> Break.insertTotals(table(a, 0), s(a, 1)));
        r.add("report.break.break_levels", "table string", "list:int", a -> Break.breakLevels(table(a, 0), s(a, 1)));
        r.add("report.break.running_total", "table string", "list:string", a -> Break.runningTotal(table(a, 0), s(a, 1)));
        r.add("report.page.breaks", "list:string int string", "list:int", a -> Page.breaks(strs(a, 0), i(a, 1), s(a, 2)));
        r.add("report.page.numbers", "list:string int string", "list:int", a -> Page.numbers(strs(a, 0), i(a, 1), s(a, 2)));
        r.add("report.page.carry", "list:string list:int", "table", a -> Page.carry(strs(a, 0), ints(a, 1)));
        r.add("report.format.blank_repeats", "table string", "table", a -> Format.blankRepeats(table(a, 0), s(a, 1)));
        r.add("report.format.display_width", "string", "int", a -> Format.displayWidth(s(a, 0)));
        r.add("report.format.fit", "string int enum enum", "string", a -> Format.fit(s(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("report.format.amount", "string int enum bool bool", "string",
                a -> Format.amount(s(a, 0), i(a, 1), i(a, 2), b(a, 3), b(a, 4)));
    }
}
