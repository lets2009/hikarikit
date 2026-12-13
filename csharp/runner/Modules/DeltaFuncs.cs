#if HAS_DELTA
using System.Collections.Generic;
using MileageTechno.HikariKit.Delta;

namespace HikariKitRunner
{
    internal static class DeltaFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "delta.diff.added", "table table string", "table",
                a => DeltaDiff.Added(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.changed_columns", "table table string", "table",
                a => DeltaDiff.ChangedColumns(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.changed_rows", "table table string", "table",
                a => DeltaDiff.ChangedRows(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.deleted", "table table string", "table",
                a => DeltaDiff.Deleted(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.diff", "table table string", "table",
                a => DeltaDiff.Diff(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.is_same", "table table string", "bool",
                a => DeltaDiff.IsSame(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "delta.diff.summary", "table table string", "list:int",
                a => DeltaDiff.Summary(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
        }
    }
}
#endif
