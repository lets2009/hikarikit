Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Ratio

    ''' <summary>時系列（ratio.series.*）</summary>
    Public NotInheritable Class Series

        Private Sub New()
        End Sub

        ''' <summary>移動平均。window は窓（1〜100000）。partial 0: 窓がそろうまで空・1: 足りない分は短い窓で</summary>
        Public Shared Function MovingAverage(values As IList(Of String), window As Long, [partial] As Long, digits As Long, mode As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                If (window < 1) OrElse (window > Scaled.NMax) Then
                    Throw Fail.Invalid(Nothing, "窓は 1〜100000 です", RatioErrorCodes.BadWindow)
                End If
                Dim pt As Integer = Rate.NeedFlag([partial])
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim pre As List(Of BigInteger) = New List(Of BigInteger)() From {BigInteger.Zero}
                For Each x As BigInteger In xs
                    pre.Add(pre(pre.Count - 1) + x)
                Next
                Dim res As List(Of String) = New List(Of String)()
                Dim i As Integer = 0
                While i < xs.Count
                    Dim lo As Long = Math.Max(0, (i - window) + 1)
                    Dim cnt As Long = (i - lo) + 1
                    If (cnt < window) AndAlso (pt = 0) Then
                        res.Add("")
                    Else
                        res.Add(Scaled.FmtDec(Scaled.DivRound(pre(i + 1) - pre(CInt(lo)), cnt, d - S, m), d))
                    End If
                    i += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesMovingAverage, New Object() {values, window, [partial], digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>累計</summary>
        Public Shared Function Cumulative(values As IList(Of String)) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim res As List(Of String) = New List(Of String)()
                Dim t As BigInteger = BigInteger.Zero
                For Each x As BigInteger In xs
                    t += x
                    res.Add(Scaled.FmtAns(t, S))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesCumulative, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>累計構成比（%）。合計 0 なら null</summary>
        Public Shared Function CumulativeShare(values As IList(Of String), digits As Long, mode As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim res As List(Of String) = New List(Of String)()
                If xs.Count = 0 Then
                    Return res
                End If
                Dim total As BigInteger = Rate.Sum(xs)
                If total.IsZero Then
                    Return Nothing
                End If
                Dim t As BigInteger = BigInteger.Zero
                For Each x As BigInteger In xs
                    t += x
                    res.Add(Scaled.FmtDec(Rate.DecRatio(t, S, total, S, 100, d, m), d))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesCumulativeShare, New Object() {values, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>指数（基準の位置の値を 100 とする）。基準が 0 なら null</summary>
        Public Shared Function Index(values As IList(Of String), basePos As Long, digits As Long, mode As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                If basePos < 1 Then
                    Throw Fail.Invalid(Nothing, "基準の位置は 1 以上です", RatioErrorCodes.BadBasePosition)
                End If
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If basePos > xs.Count Then
                    Throw Fail.Invalid(Nothing, "基準の位置が件数を超えています", RatioErrorCodes.BadBasePosition)
                End If
                Dim bs As BigInteger = xs(CInt(basePos) - 1)
                If bs.IsZero Then
                    Return Nothing
                End If
                Dim res As List(Of String) = New List(Of String)()
                For Each x As BigInteger In xs
                    res.Add(Scaled.FmtDec(Rate.DecRatio(x, S, bs, S, 100, d, m), d))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesIndex, New Object() {values, basePos, digits, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
