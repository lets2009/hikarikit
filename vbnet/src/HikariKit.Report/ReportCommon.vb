Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Report

    ''' <summary>帳票の小さな共通部品</summary>
    Friend NotInheritable Class ReportCommon

        Private Sub New()
        End Sub

        Public Const KeyMax As Integer = 8

        Public Const PerPageMax As Integer = 1000

        Public Shared Function Str(v As Long) As String
            Return v.ToString(System.Globalization.CultureInfo.InvariantCulture)
        End Function

        ''' <summary>空でなく ASCII の数字だけか</summary>
        Public Shared Function Digits(s As String) As Boolean
            Return Num.IsAsciiDigits(s)
        End Function

        ''' <summary><c>1,2,3</c>（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what</summary>
        Public Shared Function Cols(s As String, what As String) As List(Of Integer)
            Dim res As List(Of Integer) = New List(Of Integer)()
            If String.Equals(s, "") Then
                Return res
            End If
            For Each p As String In s.Split(","c)
                If (Not Digits(p)) OrElse (p.Length > 4) OrElse (Integer.Parse(p, System.Globalization.CultureInfo.InvariantCulture) < 1) Then
                    Throw Fail.Invalid(what, "列番号が不正です", ReportErrorCodes.BadColumnList)
                End If
                Dim v As Integer = Integer.Parse(p, System.Globalization.CultureInfo.InvariantCulture)
                If res.Contains(v) Then
                    Throw Fail.Invalid(what, "列番号が重複しています", ReportErrorCodes.BadColumnList)
                End If
                res.Add(v)
            Next
            Return res
        End Function

        ''' <summary>全部の行の列数が同じであること（列数を返す）</summary>
        Public Shared Function Rect(rows As IList(Of String()), Optional minw As Integer = 1) As Integer
            If rows.Count = 0 Then
                Return 0
            End If
            Dim w As Integer = rows(0).Length
            For Each r As String() In rows
                If r.Length <> w Then
                    Throw Fail.Invalid(Nothing, "行の列数がそろっていません", ReportErrorCodes.RaggedRows)
                End If
            Next
            If w < minw Then
                Throw Fail.Invalid(Nothing, "列がありません", ReportErrorCodes.NoColumns)
            End If
            Return w
        End Function

        ''' <summary>各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0</summary>
        Public Shared Function Levels(rows As IList(Of String()), keys As IList(Of Integer)) As List(Of Integer)
            Dim res As List(Of Integer) = New List(Of Integer)()
            Dim i As Integer = 0
            While i < rows.Count
                Dim lv As Integer = 0
                If i > 0 Then
                    For j As Integer = 0 To (keys.Count) - 1
                        If Not String.Equals(rows(i)(keys(j) - 1), rows(i - 1)(keys(j) - 1)) Then
                            lv = j + 1
                            Exit For
                        End If
                    Next
                End If
                res.Add(lv)
                i += 1
            End While
            Return res
        End Function

        Public Shared Function GetOr(sp As Spec, name As String, def As String) As String
            Return If(sp.Has(name), sp.[Get](name), def)
        End Function

        ''' <summary>桁そろえの前の (整数, 桁数) の列を共通の桁数にそろえる</summary>
        Public Shared Function ColValues(rows As IList(Of String()), col As Integer, ByRef S As Integer) As List(Of BigInteger)
            Dim ps As List(Of Dec) = New List(Of Dec)()
            For Each r As String() In rows
                ps.Add(Scaled.ParseDec(r(col - 1)))
            Next
            S = 0
            For Each d As Dec In ps
                If d.Sc > S Then
                    S = d.Sc
                End If
            Next
            Dim xs As List(Of BigInteger) = New List(Of BigInteger)()
            For Each d As Dec In ps
                xs.Add(Scaled.Rescale(d.M, d.Sc, S))
            Next
            Return xs
        End Function
    End Class

End Namespace
