Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Csv

    ''' <summary>Excel の列名（A〜XFD）・セル番地（<c>B2</c>・<c>$B$2</c>）・範囲（<c>A1:C3</c>）</summary>
    Public NotInheritable Class Cell

        Private Sub New()
        End Sub

        ''' <summary>列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE</summary>
        Public Shared Function ColumnToNumber(letters As String) As Integer
            Try
                If Not Core.IsLetters(letters) Then Throw Fail.Invalid(Nothing, "列名ではありません", CsvErrorCodes.BadColumnName)
                Return Core.ColNum(letters)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookCellColumnToNumber, New Object() {letters})
                Throw
            End Try
        End Function

        ''' <summary>列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE</summary>
        Public Shared Function NumberToColumn(n As Long) As String
            Try
                Return Core.ColName(n)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookCellNumberToColumn, New Object() {n})
                Throw
            End Try
        End Function

        ''' <summary>セル番地（<c>B2</c>・<c>$B$2</c>・<c>$B2</c>・<c>B$2</c>）→ [列番号, 行番号]</summary>
        Public Shared Function ParseRef(reference As String) As List(Of Integer)
            Try
                Dim c As Integer
                Dim r As Integer
                Core.ParseRef(reference, c, r)
                Return New List(Of Integer)(New Integer() {c, r})
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookCellParseRef, New Object() {reference})
                Throw
            End Try
        End Function

        ''' <summary>列番号・行番号 → セル番地。absolute 0 <c>B2</c>・1 <c>$B$2</c>・2 <c>$B2</c>・3 <c>B$2</c></summary>
        Public Shared Function FormatRef(col As Long, row As Long, absolute As Integer) As String
            Try
                If absolute < 0 OrElse absolute > 3 Then Throw Fail.Invalid(Nothing, "絶対参照の番号が不正です", ComErrorCodes.BadEnum)
                Dim name As String = Core.ColName(col)
                If row < 1 Then Throw Fail.Invalid(Nothing, "行番号は 1 以上です", CsvErrorCodes.BadRowNumber)
                If row > Core.MaxRow Then Throw Fail.Range("行が 1048576 を超えています", CsvErrorCodes.RowBeyondLimit)
                Dim ca As String = If(absolute = 1 OrElse absolute = 2, "$", "")
                Dim ra As String = If(absolute = 1 OrElse absolute = 3, "$", "")
                Return ca & name & ra & Num.Str(row)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookCellFormatRef, New Object() {col, row, absolute})
                Throw
            End Try
        End Function

        ''' <summary>範囲（<c>A1:C3</c>・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]</summary>
        Public Shared Function ParseRange(reference As String) As List(Of Integer)
            Try
                Dim colons As Integer = 0
                For Each ch As Char In reference
                    If ch = ":"c Then colons += 1
                Next
                If colons > 1 Then Throw Fail.Invalid(Nothing, "範囲の書き方が不正です", CsvErrorCodes.BadRange)
                Dim a As String = reference
                Dim b As String = reference
                Dim p As Integer = reference.IndexOf(":"c)
                If p >= 0 Then
                    a = reference.Substring(0, p)
                    b = reference.Substring(p + 1)
                End If
                Dim c1 As Integer
                Dim r1 As Integer
                Dim c2 As Integer
                Dim r2 As Integer
                Core.ParseRef(a, c1, r1)
                Core.ParseRef(b, c2, r2)
                Return New List(Of Integer)(New Integer() {Math.Min(c1, c2), Math.Min(r1, r2), Math.Max(c1, c2), Math.Max(r1, r2)})
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CsvErrorCodes.LookCellParseRange, New Object() {reference})
                Throw
            End Try
        End Function
    End Class

End Namespace
