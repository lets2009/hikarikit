Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Csv

Namespace HikariKitRunner

    Friend Module RunnerCsv

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "csv.line.quote_field", "string enum enum", "string", Function(a) Line.QuoteField(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "csv.line.neutralize_formula", "string bool", "string", Function(a) Line.NeutralizeFormula(CStr(a(0)), CBool(a(1))))
            Add(t, "csv.line.parse_record", "string enum", "table", Function(a) Line.ParseRecord(CStr(a(0)), CInt(a(1))))
            Add(t, "csv.line.format_record", "table enum enum", "string", Function(a) Line.FormatRecord(ListArgs.Table(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "csv.sheet.parse", "string enum bool", "table", Function(a) Sheet.Parse(CStr(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "csv.sheet.format", "table enum enum enum int", "string",
                Function(a) Sheet.Format(ListArgs.Table(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "csv.sheet.detect_delimiter", "string", "int", Function(a) Sheet.DetectDelimiter(CStr(a(0))))
            Add(t, "csv.sheet.record_count", "string enum", "long", Function(a) Sheet.RecordCount(CStr(a(0)), CInt(a(1))))
            Add(t, "csv.sheet.column_counts", "string enum", "list:int", Function(a) Sheet.ColumnCounts(CStr(a(0)), CInt(a(1))))
            Add(t, "csv.sheet.check_columns", "string enum long", "long", Function(a) Sheet.CheckColumns(CStr(a(0)), CInt(a(1)), CLng(a(2))))
            Add(t, "csv.sheet.get_cell", "string enum long long", "string", Function(a) Sheet.GetCell(CStr(a(0)), CInt(a(1)), CLng(a(2)), CLng(a(3))))
            Add(t, "csv.cell.column_to_number", "string", "int", Function(a) Cell.ColumnToNumber(CStr(a(0))))
            Add(t, "csv.cell.number_to_column", "long", "string", Function(a) Cell.NumberToColumn(CLng(a(0))))
            Add(t, "csv.cell.parse_ref", "string", "list:int", Function(a) Cell.ParseRef(CStr(a(0))))
            Add(t, "csv.cell.format_ref", "long long enum", "string", Function(a) Cell.FormatRef(CLng(a(0)), CLng(a(1)), CInt(a(2))))
            Add(t, "csv.cell.parse_range", "string", "list:int", Function(a) Cell.ParseRange(CStr(a(0))))
        End Sub
    End Module

End Namespace
