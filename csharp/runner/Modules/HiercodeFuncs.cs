#if HAS_HIERCODE
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Hiercode;

namespace HikariKitRunner
{
    internal static class HiercodeFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "hiercode.code.validate", "string string", "bool",
                a => HierCode.Validate((string)a[0], (string)a[1]));
            Program.Add(t, "hiercode.code.level", "string string", "int",
                a => HierCode.Level((string)a[0], (string)a[1]));
            Program.Add(t, "hiercode.code.segments", "string string", "list:string",
                a => HierCode.Segments((string)a[0], (string)a[1]));
            Program.Add(t, "hiercode.code.join", "list:string string", "string",
                a => HierCode.Join(Program.Strs(a[0]), (string)a[1]));
            Program.Add(t, "hiercode.code.parent", "string string", "string",
                a => HierCode.Parent((string)a[0], (string)a[1]));
            Program.Add(t, "hiercode.code.ancestors", "string string", "list:string",
                a => HierCode.Ancestors((string)a[0], (string)a[1]));
            Program.Add(t, "hiercode.code.is_ancestor", "string string string", "bool",
                a => HierCode.IsAncestor((string)a[0], (string)a[1], (string)a[2]));
            Program.Add(t, "hiercode.code.sort", "list:string string", "list:string",
                a => HierCode.Sort(Program.Strs(a[0]), (string)a[1]));
            Program.Add(t, "hiercode.code.to_table", "list:string string", "table",
                a => HierCode.ToTable(Program.Strs(a[0]), (string)a[1]));
            Program.Add(t, "hiercode.code.from_table", "table string", "table",
                a => HierCode.FromTable(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "hiercode.code.next_sibling", "list:string string string enum", "string",
                a => HierCode.NextSibling(Program.Strs(a[0]), (string)a[1], (string)a[2], (int)a[3]));
        }
    }
}
#endif
