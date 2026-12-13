Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Validate

Namespace HikariKitRunner

    Friend Module RunnerValidate

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "validate.rule.check_rules", "table", "int", Function(a) RuleCheck.CheckRules(ListArgs.Table(a(0))))
            Add(t, "validate.rule.check_value", "string string list:string", "int",
                Function(a) RuleCheck.CheckValue(CStr(a(0)), CStr(a(1)), ListArgs.Strings(a(2))))
            Add(t, "validate.rule.reasons", "", "table", Function(a) RuleCheck.Reasons())
            Add(t, "validate.table.check", "table table string", "table",
                Function(a) TableCheck.Check(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "validate.table.check_ref", "table list:string table list:string string", "table",
                Function(a) TableCheck.CheckRef(ListArgs.Table(a(0)), ListArgs.Strings(a(1)), ListArgs.Table(a(2)), ListArgs.Strings(a(3)), CStr(a(4))))
            Add(t, "validate.table.check_rows", "table table string", "table",
                Function(a) TableCheck.CheckRows(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "validate.table.check_sum", "table table string", "table",
                Function(a) TableCheck.CheckSum(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "validate.table.find_duplicates", "table list:string string", "table",
                Function(a) TableCheck.FindDuplicates(ListArgs.Table(a(0)), ListArgs.Strings(a(1)), CStr(a(2))))
            Add(t, "validate.table.summary", "table", "table", Function(a) TableCheck.Summary(ListArgs.Table(a(0))))
            Add(t, "validate.value.compare_decimal", "string string", "int", Function(a) ValueCheck.CompareDecimal(CStr(a(0)), CStr(a(1))))
            Add(t, "validate.value.is_charset", "string int", "bool", Function(a) ValueCheck.IsCharset(CStr(a(0)), CInt(a(1))))
            Add(t, "validate.value.is_date", "string enum", "bool", Function(a) ValueCheck.IsDate(CStr(a(0)), CInt(a(1))))
            Add(t, "validate.value.is_decimal", "string int int", "bool", Function(a) ValueCheck.IsDecimal(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "validate.value.is_email", "string enum", "bool", Function(a) ValueCheck.IsEmail(CStr(a(0)), CInt(a(1))))
            Add(t, "validate.value.is_integer", "string", "bool", Function(a) ValueCheck.IsInteger(CStr(a(0))))
            Add(t, "validate.value.is_postal", "string enum", "bool", Function(a) ValueCheck.IsPostal(CStr(a(0)), CInt(a(1))))
            Add(t, "validate.value.is_time", "string enum", "bool", Function(a) ValueCheck.IsTime(CStr(a(0)), CInt(a(1))))
            Add(t, "validate.value.is_year_month", "string", "bool", Function(a) ValueCheck.IsYearMonth(CStr(a(0))))
            Add(t, "validate.value.matches_mask", "string string", "bool", Function(a) ValueCheck.MatchesMask(CStr(a(0)), CStr(a(1))))
        End Sub
    End Module

End Namespace
