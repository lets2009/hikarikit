Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品</summary>
    Public NotInheritable Class Tables

        Private Sub New()
        End Sub

        ''' <summary>
        ''' 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる。rows を返す
        ''' </summary>
        Public Shared Function NeedColumns(rows As IList(Of String()), ParamArray ncols As Integer()) As IList(Of String())
            For Each r As String() In rows
                If Array.IndexOf(ncols, r.Length) < 0 Then
                    Dim names As New List(Of String)()
                    For Each n As Integer In ncols
                        names.Add(n.ToString(CultureInfo.InvariantCulture))
                    Next
                    Throw Fail.Shape("表の列の数が " & String.Join("・", names.ToArray()) & " ではありません")
                End If
            Next
            Return rows
        End Function

        ''' <summary>全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない）</summary>
        Public Shared Function FullwidthAsciiToHalf(s As String) As String
            Dim sb As New StringBuilder(s.Length)
            For Each c As Char In s
                Dim u As Integer = AscW(c)
                If u >= &HFF01 AndAlso u <= &HFF5E Then
                    sb.Append(ChrW(u - &HFEE0))
                ElseIf u = &H3000 Then
                    sb.Append(" "c)
                Else
                    sb.Append(c)
                End If
            Next
            Return sb.ToString()
        End Function
    End Class

    ''' <summary>文字の数え方は Unicode のコードポイント（UTF-16 のサロゲートの組を 1 文字に）。その部品</summary>
    Public NotInheritable Class CodePoints

        Private Sub New()
        End Sub

        ''' <summary>文字列 → コードポイントの並び</summary>
        Public Shared Function ToArray(s As String) As Integer()
            Dim list As New List(Of Integer)(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If Char.IsHighSurrogate(c) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    list.Add(Char.ConvertToUtf32(c, s(i + 1)))
                    i += 1
                Else
                    list.Add(AscW(c) And &HFFFF)
                End If
                i += 1
            End While
            Return list.ToArray()
        End Function

        ''' <summary>コードポイントの数</summary>
        Public Shared Function Length(s As String) As Integer
            Dim n As Integer = 0
            Dim i As Integer = 0
            While i < s.Length
                If Char.IsHighSurrogate(s(i)) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then i += 1
                n += 1
                i += 1
            End While
            Return n
        End Function

        ''' <summary>コードポイント 1 つ → 文字列</summary>
        Public Shared Function ToStr(cp As Integer) As String
            If cp < &H10000 Then Return ChrW(cp).ToString()
            Return Char.ConvertFromUtf32(cp)
        End Function

        ''' <summary>コードポイントの並び（の一部）→ 文字列</summary>
        Public Shared Function FromArray(cps As Integer(), start As Integer, count As Integer) As String
            Dim sb As New StringBuilder()
            For i As Integer = start To start + count - 1
                sb.Append(ToStr(cps(i)))
            Next
            Return sb.ToString()
        End Function
    End Class

End Namespace
