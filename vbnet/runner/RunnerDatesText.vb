Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DatesText

Namespace HikariKitRunner

    Friend Module RunnerDatesText

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "dates.text.parse_date", "string", "date",
                Function(a) DateText.ParseDate(CStr(a(0))))
            Add(t, "dates.text.format_date", "date string", "string",
                Function(a) DateText.FormatDate(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.text.format_range", "date date enum", "string",
                Function(a) DateText.FormatRange(CDate(a(0)), CDate(a(1)), CInt(a(2))))
            Add(t, "dates.text.parse_year_month", "string", "string",
                Function(a) DateText.ParseYearMonth(CStr(a(0))))
            Add(t, "dates.text.format_year_month", "string enum", "string",
                Function(a) DateText.FormatYearMonth(CStr(a(0)), CInt(a(1))))
        End Sub

    End Module

End Namespace
