#if HAS_RECONCILETOTALS
using System.Collections.Generic;
using MileageTechno.HikariKit.ReconcileTotals;

namespace HikariKitRunner
{
    internal static class ReconcileTotalsFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "reconcile_totals.total.block_hashes", "table int string", "table",
                a => Totals.BlockHashes(ListArgs.Table(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "reconcile_totals.total.column_hash", "table int string", "string",
                a => Totals.ColumnHash(ListArgs.Table(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "reconcile_totals.total.column_hash_ordered", "table int string", "string",
                a => Totals.ColumnHashOrdered(ListArgs.Table(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "reconcile_totals.total.column_sum", "table int string", "string",
                a => Totals.ColumnSum(ListArgs.Table(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "reconcile_totals.total.compare_totals", "table table", "table",
                a => Totals.CompareTotals(ListArgs.Table(a[0]), ListArgs.Table(a[1])));
            Program.Add(t, "reconcile_totals.total.control_totals", "table string string", "table",
                a => Totals.ControlTotals(ListArgs.Table(a[0]), (string)a[1], (string)a[2]));
            Program.Add(t, "reconcile_totals.total.group_totals", "table int int string", "table",
                a => Totals.GroupTotals(ListArgs.Table(a[0]), (int)a[1], (int)a[2], (string)a[3]));
            Program.Add(t, "reconcile_totals.total.row_hash", "list:string string", "string",
                a => Totals.RowHash(ListArgs.Strings(a[0]), (string)a[1]));
            Program.Add(t, "reconcile_totals.total.sha256_hex", "string", "string", a => Totals.Sha256Hex((string)a[0]));
            Program.Add(t, "reconcile_totals.total.table_hash", "table string", "string", a => Totals.TableHash(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "reconcile_totals.total.table_hash_ordered", "table string", "string",
                a => Totals.TableHashOrdered(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "reconcile_totals.total.unmatched_rows", "table table string", "table",
                a => Totals.UnmatchedRows(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
        }
    }
}
#endif
