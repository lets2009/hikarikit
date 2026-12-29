Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Csv

    ''' <summary>項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む</summary>
    Public NotInheritable Class Line

        Private Sub New()
        End Sub

        ''' <summary>項目を書く（区切り・<c>"</c>・CR・LF を含むときは <c>"</c> で囲み、中の <c>"</c> は 2 つにする）</summary>
        Public Shared Function QuoteField(s As String, delim As Integer, mode As Integer) As String
            Try
                Return Core.Quote(s, Core.Delim(delim), mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookLineQuoteField, New Object() {s, delim, mode})
                Throw
            End Try
        End Function

        ''' <summary>表計算で式として実行されうる先頭（<c>= + - @</c> タブ CR）の前に <c>'</c> を付ける。allowNumbers なら <c>-12.5</c> のような数はそのまま</summary>
        Public Shared Function NeutralizeFormula(s As String, allowNumbers As Boolean) As String
            If s.Length > 0 AndAlso ("=+-@" & ChrW(9) & ChrW(13)).IndexOf(s(0)) >= 0 Then
                If allowNumbers AndAlso Core.IsPlainNumber(s) Then Return s
                Return "'" & s
            End If
            Return s
        End Function

        ''' <summary>1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE</summary>
        Public Shared Function ParseRecord(text As String, delim As Integer) As List(Of String())
            Try
                Dim d As Char = Core.Delim(delim)
                Dim recs As List(Of String()) = Core.ParseRecords(text, d)
                If recs.Count <> 1 Then Throw Fail.Parse("1 件ではありません", Nothing, CsvErrorCodes.NotOneRecord)
                Return recs
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookLineParseRecord, New Object() {text, delim})
                Throw
            End Try
        End Function

        ''' <summary>1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）</summary>
        Public Shared Function FormatRecord(table As IList(Of String()), delim As Integer, mode As Integer) As String
            Try
                Dim d As Char = Core.Delim(delim)
                If table.Count <> 1 Then Throw Fail.Invalid(Nothing, "1 行ではありません", CsvErrorCodes.NotOneRow)
                Dim sb As New StringBuilder()
                Dim row As String() = table(0)
                For i As Integer = 0 To row.Length - 1
                    If i > 0 Then sb.Append(d)
                    sb.Append(Core.Quote(row(i), d, mode))
                Next
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookLineFormatRecord, New Object() {table, delim, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
