Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections
Imports System.Collections.Generic
Imports System.Numerics
Imports System.Text

Namespace MileageTechno.HikariKit

    ''' <summary>
    ''' エラーの文に「（引数 名前: 形）」を足す部品（内部用。各分野の DLL に取り込まれる）。
    ''' どの分野の型も参照しない。番号（ErrorCode）と場所（Where）は、例外の同名のプロパティを名前で読む。
    ''' 付けた文は例外の Data に入れ、各例外の Message がそれを返す。決まりは docs/error-detail.md。
    ''' </summary>
    Friend Module ErrorLook

        ''' <summary>例外の Data に文を入れる鍵（各分野の例外の Message が読む）</summary>
        Friend Const Key As String = "hikarikit.look"

        Private Const Marker As String = "（引数 "

        ''' <summary>付けた文があればそれを、無ければ元の文を返す（各例外の Message の中身）</summary>
        Friend Function Text(e As Exception, message As String) As String
            Dim s As String = TryCast(e.Data(Key), String)
            Return If(s, message)
        End Function

        ''' <summary>
        ''' 例外フィルター（When）から呼ぶ。いつも False を返すので、例外は捕まらずスタックも変わらない。
        ''' いちばん外側の関数が最後に呼ばれるので、その引数で書き直される。
        ''' </summary>
        Friend Function Add(e As Exception, spec As String, args As Object()) As Boolean
            Try
                Dim code As String = TryCast(Read(e, "ErrorCode"), String)
                If code Is Nothing Then Return False
                Dim msg As String = e.Message
                Dim k As Integer = msg.IndexOf(Marker, StringComparison.Ordinal)
                If k >= 0 Then msg = msg.Substring(0, k)
                e.Data(Key) = msg & Detail(spec, code, args, TryCast(Read(e, "Where"), String))
            Catch ex As Exception
                ' 文を付けられなくても、元の例外はそのまま流す
            End Try
            Return False
        End Function

        Private Function Read(e As Exception, name As String) As Object
            Dim p As System.Reflection.PropertyInfo = e.GetType().GetProperty(name)
            Return If(p Is Nothing, Nothing, p.GetValue(e, Nothing))
        End Function

        Private Function Detail(spec As String, code As String, args As Object(), where As String) As String
            Dim bar As Integer = spec.IndexOf("|"c)
            Dim head As String = spec.Substring(0, bar)
            Dim tail As String = spec.Substring(bar + 1)
            Dim at As String = Nothing
            For Each x As String In tail.Split(" "c)
                Dim eq As Integer = x.IndexOf("="c)
                If x.Substring(0, eq) = code Then
                    at = x.Substring(eq + 1)
                    Exit For
                End If
            Next
            If at Is Nothing Then Return ""
            Dim names As String() = head.Split(","c)
            Dim idx As New List(Of Integer)()
            For Each x As String In at.Split("."c)
                idx.Add(Integer.Parse(x))
            Next
            If where IsNot Nothing Then
                Dim w As String = where.Split(":"c)(0)
                Dim narrowed As New List(Of Integer)()
                For Each i As Integer In idx
                    If names(i).TrimEnd("="c, "-"c) = w Then narrowed.Add(i)
                Next
                If narrowed.Count > 0 Then idx = narrowed
            End If
            Dim sb As New StringBuilder()
            For Each i As Integer In idx
                Dim n As String = names(i)
                If sb.Length > 0 Then sb.Append("、")
                Dim last As Char = n(n.Length - 1)
                If last = "-"c Then
                    sb.Append(n.Substring(0, n.Length - 1))
                Else
                    sb.Append(n.TrimEnd("="c)).Append(": ").Append(Shape(args(i), last = "="c))
                End If
            Next
            Return Marker & sb.ToString() & "）"
        End Function

        Private Function Shape(v As Object, show As Boolean) As String
            If v Is Nothing Then Return "値なし"
            If TypeOf v Is Boolean Then Return If(show, If(CBool(v), "true", "false"), "値")
            If TypeOf v Is [Enum] Then Return IntShape(New BigInteger(Convert.ToInt64(v)), show)
            If TypeOf v Is Integer OrElse TypeOf v Is Long OrElse TypeOf v Is Short OrElse TypeOf v Is SByte OrElse TypeOf v Is Byte OrElse TypeOf v Is UShort OrElse TypeOf v Is UInteger Then
                Return IntShape(New BigInteger(Convert.ToInt64(v)), show)
            End If
            If TypeOf v Is ULong Then Return IntShape(New BigInteger(CULng(v)), show)
            If TypeOf v Is BigInteger Then Return IntShape(DirectCast(v, BigInteger), show)
            If TypeOf v Is String Then Return Chars(DirectCast(v, String))
            If TypeOf v Is Char Then Return "1 文字"
            If TypeOf v Is Byte() Then Return DirectCast(v, Byte()).Length.ToString() & " バイト"
            If TypeOf v Is DateTime OrElse TypeOf v Is DateTimeOffset Then Return "日付"
            If TypeOf v Is ICollection Then Return DirectCast(v, ICollection).Count.ToString() & " 件"
            If TypeOf v Is IEnumerable Then
                Dim n As Integer = 0
                For Each o As Object In DirectCast(v, IEnumerable)
                    n += 1
                Next
                Return n.ToString() & " 件"
            End If
            Return "値"
        End Function

        Private Function IntShape(n As BigInteger, show As Boolean) As String
            If show Then Return n.ToString()
            If n.Sign < 0 Then Return "負の数"
            Return If(n.IsZero, "0", n.ToString().Length.ToString() & " 桁の数")
        End Function

        ''' <summary>文字列の長さ（コードポイント。サロゲートの組は 1 文字）</summary>
        Private Function Chars(s As String) As String
            If s.Length = 0 Then Return "空の文字列"
            Dim n As Integer = 0
            Dim i As Integer = 0
            While i < s.Length
                If Char.IsHighSurrogate(s(i)) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then i += 1
                n += 1
                i += 1
            End While
            Return n.ToString() & " 文字"
        End Function

    End Module

End Namespace
