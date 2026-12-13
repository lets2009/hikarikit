Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Migrate

Namespace HikariKitRunner

    Friend Module RunnerMigrate

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "migrate.convert.apply", "table table string", "table",
                Function(a) MigrateConvert.Apply(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "migrate.convert.apply_column", "table int string list:string string", "table",
                Function(a) MigrateConvert.ApplyColumn(ListArgs.Table(a(0)), CInt(a(1)), CStr(a(2)), ListArgs.Strings(a(3)), CStr(a(4))))
            Add(t, "migrate.convert.check_defs", "table int", "int", Function(a) MigrateConvert.CheckDefs(ListArgs.Table(a(0)), CInt(a(1))))
            Add(t, "migrate.convert.errors", "table table string", "table",
                Function(a) MigrateConvert.Errors(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "migrate.convert.find_overflow", "table table string", "table",
                Function(a) MigrateConvert.FindOverflow(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "migrate.convert.kinds", "", "list:string", Function(a) MigrateConvert.Kinds())
            Add(t, "migrate.convert.value", "string string list:string", "string",
                Function(a) MigrateConvert.Value(CStr(a(0)), CStr(a(1)), ListArgs.Strings(a(2))))
            Add(t, "migrate.value.fit_decimal", "string int int enum", "string",
                Function(a) MigrateValue.FitDecimal(CStr(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "migrate.value.fit_int", "string int bool", "string", Function(a) MigrateValue.FitInt(CStr(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "migrate.value.fit_text", "string int enum enum", "string",
                Function(a) MigrateValue.FitText(CStr(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "migrate.value.is_blank", "string", "bool", Function(a) MigrateValue.IsBlank(CStr(a(0))))
            Add(t, "migrate.value.length", "string enum", "int", Function(a) MigrateValue.Length(CStr(a(0)), CInt(a(1))))
            Add(t, "migrate.value.pad", "string int string enum", "string",
                Function(a) MigrateValue.Pad(CStr(a(0)), CInt(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "migrate.value.parse_bool", "string", "bool", Function(a) MigrateValue.ParseBool(CStr(a(0))))
            Add(t, "migrate.value.parse_number", "string enum", "string", Function(a) MigrateValue.ParseNumber(CStr(a(0)), CInt(a(1))))
            Add(t, "migrate.value.set_scale", "string int enum", "string", Function(a) MigrateValue.SetScale(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "migrate.value.split_part", "string string int", "string", Function(a) MigrateValue.SplitPart(CStr(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "migrate.value.substr", "string int int", "string", Function(a) MigrateValue.Substr(CStr(a(0)), CInt(a(1)), CInt(a(2))))
        End Sub
    End Module

End Namespace
