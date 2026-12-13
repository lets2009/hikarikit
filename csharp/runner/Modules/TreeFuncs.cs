#if HAS_TREE
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Tree;

namespace HikariKitRunner
{
    internal static class TreeFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "tree.tree.check", "table", "table",
                a => TreeCalc.Check(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.has_cycle", "table", "bool",
                a => TreeCalc.HasCycle(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.cycle_members", "table", "list:string",
                a => TreeCalc.CycleMembers(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.roots", "table", "list:string",
                a => TreeCalc.Roots(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.orphans", "table", "list:string",
                a => TreeCalc.Orphans(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.children", "table string", "list:string",
                a => TreeCalc.Children(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "tree.tree.descendants", "table string bool", "list:string",
                a => TreeCalc.Descendants(Program.Tbl(a[0]), (string)a[1], (bool)a[2]));
            Program.Add(t, "tree.tree.ancestors", "table string", "list:string",
                a => TreeCalc.Ancestors(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "tree.tree.path", "table string string", "string",
                a => TreeCalc.Path(Program.Tbl(a[0]), (string)a[1], (string)a[2]));
            Program.Add(t, "tree.tree.depth", "table string enum", "int",
                a => TreeCalc.Depth(Program.Tbl(a[0]), (string)a[1], (int)a[2]));
            Program.Add(t, "tree.tree.is_leaf", "table string", "bool",
                a => TreeCalc.IsLeaf(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "tree.tree.leaves", "table", "list:string",
                a => TreeCalc.Leaves(Program.Tbl(a[0])));
            Program.Add(t, "tree.tree.subtree_size", "table string", "int",
                a => TreeCalc.SubtreeSize(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "tree.tree.is_descendant", "table string string", "bool",
                a => TreeCalc.IsDescendant(Program.Tbl(a[0]), (string)a[1], (string)a[2]));
            Program.Add(t, "tree.tree.lowest_common_ancestor", "table string string", "string",
                a => TreeCalc.LowestCommonAncestor(Program.Tbl(a[0]), (string)a[1], (string)a[2]));
            Program.Add(t, "tree.tree.would_cycle", "table string string", "bool",
                a => TreeCalc.WouldCycle(Program.Tbl(a[0]), (string)a[1], (string)a[2]));
            Program.Add(t, "tree.tree.dfs_order", "table enum", "table",
                a => TreeCalc.DfsOrder(Program.Tbl(a[0]), (int)a[1]));
            Program.Add(t, "tree.tree.rollup", "table enum", "table",
                a => TreeCalc.Rollup(Program.Tbl(a[0]), (int)a[1]));
        }
    }
}
#endif
