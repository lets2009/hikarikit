Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Csv

    ''' <summary>CSV 全体の読み書き</summary>
    Public NotInheritable Class Sheet

        Private Sub New()
        End Sub

        ''' <summary>CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE</summary>
        Public Shared Function Parse(text As String, delim As Integer, bom As Boolean) As List(Of String())
            Try
                Return Core.SheetParse(text, delim, bom)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetParse, New Object() {text, delim, bom})
                Throw
            End Try
        End Function

        ''' <summary>表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）</summary>
        Public Shared Function Format(table As IList(Of String()), delim As Integer, newline As Integer, mode As Integer, flags As Integer) As String
            Try
                Dim d As Char = Core.Delim(delim)
                Dim nl As String = Core.Newline(newline)
                If flags < 0 OrElse flags > 3 Then Throw Fail.Invalid(Nothing, "flags が不正です", CsvErrorCodes.BadFlags)
                Dim sb As New StringBuilder()
                If (flags And 1) <> 0 Then sb.Append(Core.Bom)
                For r As Integer = 0 To table.Count - 1
                    If r > 0 Then sb.Append(nl)
                    Dim row As String() = table(r)
                    For i As Integer = 0 To row.Length - 1
                        If i > 0 Then sb.Append(d)
                        sb.Append(Core.Quote(row(i), d, mode))
                    Next
                Next
                If (flags And 2) <> 0 AndAlso table.Count > 0 Then sb.Append(nl)
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetFormat, New Object() {table, delim, newline, mode, flags})
                Throw
            End Try
        End Function

        ''' <summary>区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）</summary>
        Public Shared Function DetectDelimiter(text As String) As Integer
            If text.Length > 0 AndAlso text(0) = Core.Bom Then text = text.Substring(1)
            Dim counts As Integer() = New Integer(3) {}
            Dim inq As Boolean = False
            Dim i As Integer = 0
            While i < text.Length
                Dim c As Char = text(i)
                If c = """"c Then
                    If inq AndAlso i + 1 < text.Length AndAlso text(i + 1) = """"c Then
                        i += 2
                        Continue While
                    End If
                    inq = Not inq
                ElseIf Not inq Then
                    If c = ChrW(13) OrElse c = ChrW(10) Then
                        If counts(0) + counts(1) + counts(2) + counts(3) <> 0 Then Exit While
                    Else
                        For k As Integer = 0 To 3
                            If c = Core.DelimAt(k) Then counts(k) += 1
                        Next
                    End If
                End If
                i += 1
            End While
            Dim best As Integer = 0
            Dim bc As Integer = counts(0)
            For k As Integer = 1 To 3
                If counts(k) > bc Then
                    best = k
                    bc = counts(k)
                End If
            Next
            Return best
        End Function

        ''' <summary>件数（BOM は読み飛ばす）</summary>
        Public Shared Function RecordCount(text As String, delim As Integer) As Long
            Try
                Return Core.SheetParse(text, delim, True).Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetRecordCount, New Object() {text, delim})
                Throw
            End Try
        End Function

        ''' <summary>各行の項目の数</summary>
        Public Shared Function ColumnCounts(text As String, delim As Integer) As List(Of Integer)
            Try
                Dim o As New List(Of Integer)()
                For Each r As String() In Core.SheetParse(text, delim, True)
                    o.Add(r.Length)
                Next
                Return o
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetColumnCounts, New Object() {text, delim})
                Throw
            End Try
        End Function

        ''' <summary>項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID</summary>
        Public Shared Function CheckColumns(text As String, delim As Integer, expected As Long) As Long
            Try
                If expected < 0 Then Throw Fail.Invalid(Nothing, "項目の数が負です", CsvErrorCodes.NegativeColumnCount)
                Dim counts As List(Of Integer) = ColumnCounts(text, delim)
                If counts.Count = 0 Then Return 0
                Dim want As Long = If(expected = 0, CLng(counts(0)), expected)
                For i As Integer = 0 To counts.Count - 1
                    If counts(i) <> want Then Return i + 1
                Next
                Return 0
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetCheckColumns, New Object() {text, delim, expected})
                Throw
            End Try
        End Function

        ''' <summary>row 行目（1 始まり）・col 列目の項目。範囲の外は null。row・col が 1 未満は !INVALID</summary>
        Public Shared Function GetCell(text As String, delim As Integer, row As Long, col As Long) As String
            Try
                If row < 1 OrElse col < 1 Then Throw Fail.Invalid(Nothing, "行・列は 1 以上です", CsvErrorCodes.RowColTooSmall)
                Dim recs As List(Of String()) = Core.SheetParse(text, delim, True)
                If row > recs.Count OrElse col > recs(CInt(row - 1)).Length Then Return Nothing
                Return recs(CInt(row - 1))(CInt(col - 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetGetCell, New Object() {text, delim, row, col})
                Throw
            End Try
        End Function
    End Class

End Namespace
