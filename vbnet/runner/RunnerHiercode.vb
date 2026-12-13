Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Hiercode

Namespace HikariKitRunner

    Friend Module RunnerHiercode

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "hiercode.code.validate", "string string", "bool", Function(a) HierCode.Validate(CStr(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.level", "string string", "int", Function(a) HierCode.Level(CStr(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.segments", "string string", "list:string", Function(a) HierCode.Segments(CStr(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.join", "list:string string", "string", Function(a) HierCode.Join(Strs(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.parent", "string string", "string", Function(a) HierCode.Parent(CStr(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.ancestors", "string string", "list:string", Function(a) HierCode.Ancestors(CStr(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.is_ancestor", "string string string", "bool", Function(a) HierCode.IsAncestor(CStr(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "hiercode.code.sort", "list:string string", "list:string", Function(a) HierCode.Sort(Strs(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.to_table", "list:string string", "table", Function(a) HierCode.ToTable(Strs(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.from_table", "table string", "table", Function(a) HierCode.FromTable(Tbl(a(0)), CStr(a(1))))
            Add(t, "hiercode.code.next_sibling", "list:string string string enum", "string",
                Function(a) HierCode.NextSibling(Strs(a(0)), CStr(a(1)), CStr(a(2)), CInt(a(3))))
        End Sub

    End Module

End Namespace
