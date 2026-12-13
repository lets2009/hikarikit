Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Tree

Namespace HikariKitRunner

    Friend Module RunnerTree

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "tree.tree.check", "table", "table", Function(a) TreeCalc.Check(Tbl(a(0))))
            Add(t, "tree.tree.has_cycle", "table", "bool", Function(a) TreeCalc.HasCycle(Tbl(a(0))))
            Add(t, "tree.tree.cycle_members", "table", "list:string", Function(a) TreeCalc.CycleMembers(Tbl(a(0))))
            Add(t, "tree.tree.roots", "table", "list:string", Function(a) TreeCalc.Roots(Tbl(a(0))))
            Add(t, "tree.tree.orphans", "table", "list:string", Function(a) TreeCalc.Orphans(Tbl(a(0))))
            Add(t, "tree.tree.children", "table string", "list:string", Function(a) TreeCalc.Children(Tbl(a(0)), CStr(a(1))))
            Add(t, "tree.tree.descendants", "table string bool", "list:string", Function(a) TreeCalc.Descendants(Tbl(a(0)), CStr(a(1)), CBool(a(2))))
            Add(t, "tree.tree.ancestors", "table string", "list:string", Function(a) TreeCalc.Ancestors(Tbl(a(0)), CStr(a(1))))
            Add(t, "tree.tree.path", "table string string", "string", Function(a) TreeCalc.Path(Tbl(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "tree.tree.depth", "table string enum", "int", Function(a) TreeCalc.Depth(Tbl(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "tree.tree.is_leaf", "table string", "bool", Function(a) TreeCalc.IsLeaf(Tbl(a(0)), CStr(a(1))))
            Add(t, "tree.tree.leaves", "table", "list:string", Function(a) TreeCalc.Leaves(Tbl(a(0))))
            Add(t, "tree.tree.subtree_size", "table string", "int", Function(a) TreeCalc.SubtreeSize(Tbl(a(0)), CStr(a(1))))
            Add(t, "tree.tree.is_descendant", "table string string", "bool", Function(a) TreeCalc.IsDescendant(Tbl(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "tree.tree.lowest_common_ancestor", "table string string", "string",
                Function(a) TreeCalc.LowestCommonAncestor(Tbl(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "tree.tree.would_cycle", "table string string", "bool", Function(a) TreeCalc.WouldCycle(Tbl(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "tree.tree.dfs_order", "table enum", "table", Function(a) TreeCalc.DfsOrder(Tbl(a(0)), CInt(a(1))))
            Add(t, "tree.tree.rollup", "table enum", "table", Function(a) TreeCalc.Rollup(Tbl(a(0)), CInt(a(1))))
        End Sub

    End Module

End Namespace
