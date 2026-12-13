#if HAS_REPORT
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Report;

namespace HikariKitRunner
{
    internal static class ReportFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "report.break.insert_totals", "table string", "table",
                a => Break.InsertTotals(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "report.break.break_levels", "table string", "list:int",
                a => Break.BreakLevels(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "report.break.running_total", "table string", "list:string",
                a => Break.RunningTotal(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "report.page.breaks", "list:string int string", "list:int",
                a => Page.Breaks(Program.Strs(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "report.page.numbers", "list:string int string", "list:int",
                a => Page.Numbers(Program.Strs(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "report.page.carry", "list:string list:int", "table",
                a => Page.Carry(Program.Strs(a[0]), Program.Longs(a[1])));
            Program.Add(t, "report.format.blank_repeats", "table string", "table",
                a => Format.BlankRepeats(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "report.format.display_width", "string", "int",
                a => Format.DisplayWidth((string)a[0]));
            Program.Add(t, "report.format.fit", "string int enum enum", "string",
                a => Format.Fit((string)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "report.format.amount", "string int enum bool bool", "string",
                a => Format.Amount((string)a[0], (int)a[1], (int)a[2], (bool)a[3], (bool)a[4]));
        }
    }
}
#endif
