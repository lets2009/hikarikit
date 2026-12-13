Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Codemap

Namespace HikariKitRunner

    Friend Module RunnerCodemap

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "codemap.map.apply", "string table string", "string", Function(a) CodeMap.Apply(CStr(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "codemap.map.apply_all", "list:string table string", "list:string",
                Function(a) CodeMap.ApplyAll(ListArgs.Strings(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "codemap.map.apply_column", "table int table string", "table",
                Function(a) CodeMap.ApplyColumn(ListArgs.Table(a(0)), CInt(a(1)), ListArgs.Table(a(2)), CStr(a(3))))
            Add(t, "codemap.map.check", "table string", "table", Function(a) CodeMap.Check(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "codemap.map.compose", "table table string", "table",
                Function(a) CodeMap.Compose(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "codemap.map.find_cycles", "table string", "table", Function(a) CodeMap.FindCycles(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "codemap.map.invert", "table string", "table", Function(a) CodeMap.Invert(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "codemap.map.many_to_one", "table string", "table", Function(a) CodeMap.ManyToOne(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "codemap.map.normalize_key", "string int", "string", Function(a) CodeMap.NormalizeKey(CStr(a(0)), CInt(a(1))))
            Add(t, "codemap.map.one_to_many", "table string", "table", Function(a) CodeMap.OneToMany(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "codemap.map.unmapped", "list:string table string", "list:string",
                Function(a) CodeMap.Unmapped(ListArgs.Strings(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "codemap.map.unused", "list:string table string", "list:string",
                Function(a) CodeMap.Unused(ListArgs.Strings(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
        End Sub
    End Module

End Namespace
