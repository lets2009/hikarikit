Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Csv

    ''' <summary>
    ''' CSV・TSV の共通の部品。標準ライブラリの CSV の機能も浮動小数点も使わない。
    ''' 表は「行 × 文字列の列」。区切り delim: 0 <c>,</c>・1 タブ・2 <c>;</c>・3 <c>|</c>
    ''' </summary>
    Friend NotInheritable Class Core

        Private Sub New()
        End Sub

        Friend Const MaxCol As Integer = 16384           ' Excel の列の数（XFD）
        Friend Const MaxRow As Integer = 1048576         ' Excel の行の数
        Friend Const MaxRecords As Integer = 1000000
        Friend Shared ReadOnly Bom As Char = ChrW(&HFEFF)
        Private Shared ReadOnly Delims As Char() = New Char() {","c, ChrW(9), ";"c, "|"c}
        Private Shared ReadOnly Newlines As String() = New String() {ChrW(13) & ChrW(10), ChrW(10), ChrW(13)}

        Friend Shared Function Delim(d As Integer) As Char
            If d < 0 OrElse d > 3 Then Throw Fail.Invalid(Nothing, "区切りの番号が不正です", ComErrorCodes.BadEnum)
            Return Delims(d)
        End Function

        Friend Shared Function DelimAt(k As Integer) As Char
            Return Delims(k)
        End Function

        Friend Shared Function Newline(n As Integer) As String
            If n < 0 OrElse n > 2 Then Throw Fail.Invalid(Nothing, "改行の番号が不正です", ComErrorCodes.BadEnum)
            Return Newlines(n)
        End Function

        Friend Shared Function Digits(t As String) As Boolean
            If t.Length = 0 Then Return False
            For Each c As Char In t
                If AscW(c) < AscW("0"c) OrElse AscW(c) > AscW("9"c) Then Return False
            Next
            Return True
        End Function

        Friend Shared Function IsPlainNumber(s As String) As Boolean
            Dim t As String = If(s.Length > 0 AndAlso s(0) = "-"c, s.Substring(1), s)
            If t.Length = 0 Then Return False
            Dim dot As Integer = t.IndexOf("."c)
            If dot >= 0 Then Return Digits(t.Substring(0, dot)) AndAlso Digits(t.Substring(dot + 1))
            Return Digits(t)
        End Function

        Friend Shared Function Quote(s As String, d As Char, mode As Integer) As String
            If mode < 0 OrElse mode > 2 Then Throw Fail.Invalid(Nothing, "引用の番号が不正です", ComErrorCodes.BadEnum)
            Dim need As Boolean = s.IndexOf(d) >= 0 OrElse s.IndexOf(""""c) >= 0 OrElse s.IndexOf(ChrW(13)) >= 0 OrElse s.IndexOf(ChrW(10)) >= 0
            If mode = 1 Then
                need = True
            ElseIf mode = 2 Then
                need = need OrElse Not (s.Length = 0 OrElse IsPlainNumber(s))
            End If
            Return If(need, """" & s.Replace("""", """""") & """", s)
        End Function

        ''' <summary>text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字</summary>
        Friend Shared Function ParseRecords(text As String, d As Char) As List(Of String())
            Dim recs As New List(Of String())()
            Dim i As Integer = 0
            Dim n As Integer = text.Length
            While i < n
                Dim row As New List(Of String)()
                While True
                    If i < n AndAlso text(i) = """"c Then
                        i += 1
                        Dim buf As New StringBuilder()
                        While True
                            If i >= n Then Throw Fail.Parse("引用符が閉じていません", Nothing, CsvErrorCodes.UnclosedQuote)
                            Dim c As Char = text(i)
                            If c = """"c Then
                                If i + 1 < n AndAlso text(i + 1) = """"c Then
                                    buf.Append(""""c)
                                    i += 2
                                    Continue While
                                End If
                                i += 1
                                Exit While
                            End If
                            buf.Append(c)
                            i += 1
                        End While
                        row.Add(buf.ToString())
                        If i < n AndAlso text(i) <> d AndAlso text(i) <> ChrW(13) AndAlso text(i) <> ChrW(10) Then
                            Throw Fail.Parse("閉じ引用符のあとに余計な文字があります", Nothing, CsvErrorCodes.TextAfterQuote)
                        End If
                    Else
                        Dim j As Integer = i
                        While j < n AndAlso text(j) <> d AndAlso text(j) <> ChrW(13) AndAlso text(j) <> ChrW(10)
                            j += 1
                        End While
                        row.Add(text.Substring(i, j - i))
                        i = j
                    End If
                    If i < n AndAlso text(i) = d Then
                        i += 1
                        If i >= n Then
                            row.Add("")
                            Exit While
                        End If
                        Continue While
                    End If
                    Exit While
                End While
                recs.Add(row.ToArray())
                If recs.Count > MaxRecords Then Throw Fail.Range("行が多すぎます", CsvErrorCodes.TooManyRecords)
                If i < n Then
                    If text(i) = ChrW(13) Then
                        i += If(i + 1 < n AndAlso text(i + 1) = ChrW(10), 2, 1)
                    Else
                        i += 1
                    End If
                End If
            End While
            Return recs
        End Function

        Friend Shared Function SheetParse(text As String, delim As Integer, bom As Boolean) As List(Of String())
            Dim d As Char = Core.Delim(delim)
            If bom AndAlso text.Length > 0 AndAlso text(0) = Core.Bom Then text = text.Substring(1)
            Return ParseRecords(text, d)
        End Function

        ' ---------------------------------------------------------------- Excel の列名・セル番地
        Friend Shared Function ColNum(letters As String) As Integer
            Dim v As Integer = 0
            For Each c As Char In letters
                Dim ac As Integer = AscW(c)
                v = v * 26 + If(ac >= AscW("a"c) AndAlso ac <= AscW("z"c), ac - AscW("a"c) + 1, ac - AscW("A"c) + 1)
                If v > MaxCol Then Throw Fail.Range("列が XFD を超えています", CsvErrorCodes.ColumnBeyondXfd)
            Next
            Return v
        End Function

        Friend Shared Function IsLetters(s As String) As Boolean
            If s.Length = 0 Then Return False
            For Each c As Char In s
                If Not IsAsciiLetter(c) Then Return False
            Next
            Return True
        End Function

        Private Shared Function IsAsciiLetter(c As Char) As Boolean
            Dim ac As Integer = AscW(c)
            Return (ac >= AscW("A"c) AndAlso ac <= AscW("Z"c)) OrElse (ac >= AscW("a"c) AndAlso ac <= AscW("z"c))
        End Function

        Friend Shared Function ColName(n As Long) As String
            If n < 1 Then Throw Fail.Invalid(Nothing, "列番号は 1 以上です", CsvErrorCodes.ColumnNumberTooSmall)
            If n > MaxCol Then Throw Fail.Range("列番号が 16384 を超えています", CsvErrorCodes.ColumnBeyondXfd)
            Dim o As New StringBuilder()
            While n > 0
                Dim r As Long = (n - 1) Mod 26
                n = (n - 1) \ 26
                o.Insert(0, ChrW(CInt(65 + r)))
            End While
            Return o.ToString()
        End Function

        Friend Shared Sub ParseRef(s As String, <System.Runtime.InteropServices.Out> ByRef col As Integer, <System.Runtime.InteropServices.Out> ByRef row As Integer)
            Dim i As Integer = 0
            If s.Length > 0 AndAlso s(0) = "$"c Then i = 1
            Dim j As Integer = i
            While j < s.Length AndAlso IsAsciiLetter(s(j))
                j += 1
            End While
            Dim letters As String = s.Substring(i, j - i)
            If letters.Length = 0 Then Throw Fail.Invalid(Nothing, "列の英字がありません", CsvErrorCodes.BadColumnName)
            If j < s.Length AndAlso s(j) = "$"c Then j += 1
            Dim digs As String = s.Substring(j)
            If digs.Length = 0 OrElse Not Digits(digs) OrElse digs(0) = "0"c Then Throw Fail.Invalid(Nothing, "行番号が不正です", CsvErrorCodes.BadRowNumber)
            col = ColNum(letters)
            If digs.Length > 7 OrElse Long.Parse(digs, CultureInfo.InvariantCulture) > MaxRow Then
                Throw Fail.Range("行が 1048576 を超えています", CsvErrorCodes.RowBeyondLimit)
            End If
            row = Integer.Parse(digs, CultureInfo.InvariantCulture)
        End Sub
    End Class

End Namespace
