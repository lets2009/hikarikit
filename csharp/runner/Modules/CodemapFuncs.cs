#if HAS_CODEMAP
using System.Collections.Generic;
using MileageTechno.HikariKit.Codemap;

namespace HikariKitRunner
{
    internal static class CodemapFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "codemap.map.apply", "string table string", "string", a => CodeMap.Apply((string)a[0], ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "codemap.map.apply_all", "list:string table string", "list:string",
                a => CodeMap.ApplyAll(ListArgs.Strings(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "codemap.map.apply_column", "table int table string", "table",
                a => CodeMap.ApplyColumn(ListArgs.Table(a[0]), (int)a[1], ListArgs.Table(a[2]), (string)a[3]));
            Program.Add(t, "codemap.map.check", "table string", "table", a => CodeMap.Check(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "codemap.map.compose", "table table string", "table",
                a => CodeMap.Compose(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "codemap.map.find_cycles", "table string", "table", a => CodeMap.FindCycles(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "codemap.map.invert", "table string", "table", a => CodeMap.Invert(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "codemap.map.many_to_one", "table string", "table", a => CodeMap.ManyToOne(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "codemap.map.normalize_key", "string int", "string", a => CodeMap.NormalizeKey((string)a[0], (int)a[1]));
            Program.Add(t, "codemap.map.one_to_many", "table string", "table", a => CodeMap.OneToMany(ListArgs.Table(a[0]), (string)a[1]));
            Program.Add(t, "codemap.map.unmapped", "list:string table string", "list:string",
                a => CodeMap.Unmapped(ListArgs.Strings(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "codemap.map.unused", "list:string table string", "list:string",
                a => CodeMap.Unused(ListArgs.Strings(a[0]), ListArgs.Table(a[1]), (string)a[2]));
        }
    }
}
#endif
