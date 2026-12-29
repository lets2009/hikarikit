Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Stats

    ''' <summary>基本の統計（stats.basic.*）。値の一覧は小数の文字列のリスト（空のリストは 0 件）。値が無いときは null</summary>
    Public NotInheritable Class StatsCalc

        Private Sub New()
        End Sub

        Private Shared Function ModeCounts(xs As List(Of BigInteger)) As Dictionary(Of BigInteger, Integer)
            Dim cnt As Dictionary(Of BigInteger, Integer) = New Dictionary(Of BigInteger, Integer)()
            For Each x As BigInteger In xs
                Dim c As Integer
                cnt.TryGetValue(x, c)
                cnt(x) = c + 1
            Next
            Return cnt
        End Function

        ''' <summary>昇順の ys の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman &amp; Fan (1996)</summary>
        Private Shared Function QuantileRat(ys As List(Of BigInteger), a As BigInteger, b As BigInteger, method As Integer) As BigInteger()
            Dim n As Integer = ys.Count
            Dim X As Func(Of BigInteger, BigInteger) = Function(k As BigInteger) As BigInteger
                If k < 1 Then
                    Return ys(0)
                End If
                If k > n Then
                    Return ys(n - 1)
                End If
                Return ys(CInt(k) - 1)
            End Function
            If method = 1 Then
                Dim j1 As BigInteger = Num.FloorDiv(((n * a) + b) - 1, b)
                Return New BigInteger() {X(j1), BigInteger.One}
            End If
            If method = 2 Then
                Dim na2 As BigInteger = n * a
                If Num.FloorMod(na2, b).IsZero Then
                    Dim j2 As BigInteger = Num.FloorDiv(na2, b)
                    Return New BigInteger() {X(j2) + X(j2 + 1), New BigInteger(2)}
                End If
                Return New BigInteger() {X(Num.FloorDiv((na2 + b) - 1, b)), BigInteger.One}
            End If
            If method = 3 Then
                Dim H3 As BigInteger = (2 * n * a) - b
                Dim D2 As BigInteger = 2 * b
                Dim j3 As BigInteger = Num.FloorDiv(H3, D2)
                Dim r3 As BigInteger = Num.FloorMod(H3, D2)
                Dim gamma0 As Boolean = r3.IsZero AndAlso Num.FloorMod(j3, 2).IsZero
                Return New BigInteger() {If(gamma0, X(j3), X(j3 + 1)), BigInteger.One}
            End If
            Dim na As BigInteger = n * a
            Dim H As BigInteger = Nothing
            Dim Dn As BigInteger = Nothing
            If method = 4 Then
                H = na
                Dn = b
            ElseIf method = 5 Then
                H = (2 * na) + b
                Dn = 2 * b
            ElseIf method = 6 Then
                H = (n + 1) * a
                Dn = b
            ElseIf method = 7 Then
                H = ((n - 1) * a) + b
                Dn = b
            ElseIf method = 8 Then
                H = (((3 * n) + 1) * a) + b
                Dn = 3 * b
            Else
                H = (((8 * n) + 2) * a) + (3 * b)
                Dn = 8 * b
            End If
            Dim j As BigInteger = Num.FloorDiv(H, Dn)
            Dim r As BigInteger = Num.FloorMod(H, Dn)
            Return New BigInteger() {(X(j) * (Dn - r)) + (X(j + 1) * r), Dn}
        End Function

        ''' <summary>分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)</summary>
        Private Shared Function ParseP(p As String) As BigInteger()
            Dim d As Dec = Scaled.ParseDec(p)
            If (d.Sc > 4) OrElse (d.M.Sign < 0) OrElse (d.M > Num.Pow10(d.Sc)) Then
                Throw Fail.Invalid(Nothing, "位置は 0〜1（小数点以下 4 桁まで）です", StatsErrorCodes.BadQuantilePosition)
            End If
            Return New BigInteger() {d.M, Num.Pow10(d.Sc)}
        End Function

        Private Shared Function NeedMethod(method As Long) As Integer
            If (method < 1) OrElse (method > 9) Then
                Throw Fail.Invalid(Nothing, "方法は 1〜9 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(method)
        End Function

        Private Shared Function NeedFlag(v As Long) As Integer
            If (v < 0) OrElse (v > 1) Then
                Throw Fail.Invalid(Nothing, "0 か 1 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(v)
        End Function

        ''' <summary>n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい</summary>
        Private Shared Function Ss(xs As List(Of BigInteger)) As BigInteger
            Dim n As Integer = xs.Count
            Dim t As BigInteger = BigInteger.Zero
            Dim q As BigInteger = BigInteger.Zero
            For Each x As BigInteger In xs
                Dim r As BigInteger = x - xs(0)
                t += r
                q += r * r
            Next
            Return (n * q) - (t * t)
        End Function

        Private Shared Function VarDen(n As Integer, kind As Integer) As BigInteger
            Return If(kind = 0, CType(n, BigInteger) * n, CType(n, BigInteger) * (n - 1))
        End Function

        Private Shared Function Sum(xs As List(Of BigInteger)) As BigInteger
            Dim s As BigInteger = BigInteger.Zero
            For Each x As BigInteger In xs
                s += x
            Next
            Return s
        End Function

        Private Shared Function Min(xs As List(Of BigInteger)) As BigInteger
            Dim m As BigInteger = xs(0)
            For Each x As BigInteger In xs
                If x < m Then
                    m = x
                End If
            Next
            Return m
        End Function

        Private Shared Function Max(xs As List(Of BigInteger)) As BigInteger
            Dim m As BigInteger = xs(0)
            For Each x As BigInteger In xs
                If x > m Then
                    m = x
                End If
            Next
            Return m
        End Function

        ''' <summary>件数</summary>
        Public Shared Function Count(values As IList(Of String)) As Integer
            Try
                Dim S As Integer
                Return Scaled.ParseDlist(values, S).Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicCount, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>合計（答えが 64 ビットに入らなければ !RANGE）</summary>
        Public Shared Function Sum(values As IList(Of String)) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Return Scaled.FmtAns(Sum(xs), S)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicSum, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>最小（空なら null）</summary>
        Public Shared Function Min(values As IList(Of String)) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Return If(xs.Count > 0, Scaled.FmtDec(Min(xs), S), CType(Nothing, String))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMin, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>最大（空なら null）</summary>
        Public Shared Function Max(values As IList(Of String)) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Return If(xs.Count > 0, Scaled.FmtDec(Max(xs), S), CType(Nothing, String))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMax, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>範囲（最大 − 最小。空なら null）</summary>
        Public Shared Function Range(values As IList(Of String)) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Return If(xs.Count > 0, Scaled.FmtDec(Max(xs) - Min(xs), S), CType(Nothing, String))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicRange, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>平均（空なら null）</summary>
        Public Shared Function Mean(values As IList(Of String), digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                Return Scaled.FmtDec(Scaled.ScaledDiv(Sum(xs), xs.Count, S, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMean, New Object() {values, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>中央値（空なら null）</summary>
        Public Shared Function Median(values As IList(Of String), digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                xs.Sort()
                Dim n As Integer = xs.Count
                If (n Mod 2) = 1 Then
                    Return Scaled.FmtDec(Scaled.ScaledDiv(xs(n \ 2), 1, S, d, m), d)
                End If
                Return Scaled.FmtDec(Scaled.ScaledDiv(xs((n \ 2) - 1) + xs(n \ 2), 2, S, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMedian, New Object() {values, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>最頻値（tie 0: 小さい方・1: 大きい方）。全部 1 回ずつなら null</summary>
        Public Shared Function Mode(values As IList(Of String), tie As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim t As Integer = NeedFlag(tie)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                Dim cnt As Dictionary(Of BigInteger, Integer) = ModeCounts(xs)
                Dim mx As Integer = cnt.Values.Max()
                If mx = 1 Then
                    Return Nothing
                End If
                Dim cands As List(Of BigInteger) = cnt.Where(Function(kv As KeyValuePair(Of BigInteger, Integer)) kv.Value = mx).[Select](Function(kv As KeyValuePair(Of BigInteger, Integer)) kv.Key).ToList()
                cands.Sort()
                Return Scaled.FmtDec(If(t = 0, cands(0), cands(cands.Count - 1)), S)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMode, New Object() {values, tie})
                Throw
            End Try
        End Function

        ''' <summary>最頻値の全部（昇順）。全部 1 回ずつなら null</summary>
        Public Shared Function Modes(values As IList(Of String)) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                Dim cnt As Dictionary(Of BigInteger, Integer) = ModeCounts(xs)
                Dim mx As Integer = cnt.Values.Max()
                If mx = 1 Then
                    Return Nothing
                End If
                Dim cands As List(Of BigInteger) = cnt.Where(Function(kv As KeyValuePair(Of BigInteger, Integer)) kv.Value = mx).[Select](Function(kv As KeyValuePair(Of BigInteger, Integer)) kv.Key).ToList()
                cands.Sort()
                Return cands.[Select](Function(k As BigInteger) Scaled.FmtDec(k, S)).ToList()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicModes, New Object() {values})
                Throw
            End Try
        End Function

        ''' <summary>分位（p は 0〜1 の小数・方法 1〜9）</summary>
        Public Shared Function Quantile(values As IList(Of String), p As String, method As Long, digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim pr As BigInteger() = ParseP(p)
                Dim meth As Integer = NeedMethod(method)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                xs.Sort()
                Dim q As BigInteger() = QuantileRat(xs, pr(0), pr(1), meth)
                Return Scaled.FmtDec(Scaled.ScaledDiv(q(0), q(1), S, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicQuantile, New Object() {values, p, method, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>四分位範囲</summary>
        Public Shared Function Iqr(values As IList(Of String), method As Long, digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim meth As Integer = NeedMethod(method)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count = 0 Then
                    Return Nothing
                End If
                xs.Sort()
                Dim a As BigInteger() = QuantileRat(xs, 1, 4, meth)
                Dim b As BigInteger() = QuantileRat(xs, 3, 4, meth)
                Return Scaled.FmtDec(Scaled.ScaledDiv((b(0) * a(1)) - (a(0) * b(1)), a(1) * b(1), S, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicIqr, New Object() {values, method, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>分散（kind 0: 母集団・1: 標本）</summary>
        Public Shared Function Variance(values As IList(Of String), kind As Long, digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim k As Integer = NeedFlag(kind)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim n As Integer = xs.Count
                If (n = 0) OrElse ((k = 1) AndAlso (n < 2)) Then
                    Return Nothing
                End If
                Dim w As BigInteger = Ss(xs)
                Return Scaled.FmtDec(Scaled.ScaledDiv(w, VarDen(n, k), 2 * S, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicVariance, New Object() {values, kind, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>標準偏差</summary>
        Public Shared Function Stddev(values As IList(Of String), kind As Long, digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim k As Integer = NeedFlag(kind)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim n As Integer = xs.Count
                If (n = 0) OrElse ((k = 1) AndAlso (n < 2)) Then
                    Return Nothing
                End If
                Dim w As BigInteger = Ss(xs)
                Return Scaled.FmtDec(Scaled.SqrtRatioRound(w, VarDen(n, k) * Scaled.Pow10(2 * S), d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicStddev, New Object() {values, kind, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>共分散</summary>
        Public Shared Function Covariance(xsIn As IList(Of String), ysIn As IList(Of String), kind As Long, digits As Long, mode As Long) As String
            Try
                Dim sx As Integer
                Dim sy As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(xsIn, sx)
                Dim ys As List(Of BigInteger) = Scaled.ParseDlist(ysIn, sy)
                Dim k As Integer = NeedFlag(kind)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count <> ys.Count Then
                    Throw Fail.Invalid(Nothing, "件数が違います", StatsErrorCodes.CountMismatch)
                End If
                Dim n As Integer = xs.Count
                If (n = 0) OrElse ((k = 1) AndAlso (n < 2)) Then
                    Return Nothing
                End If
                Dim tx As BigInteger = BigInteger.Zero
                Dim ty As BigInteger = BigInteger.Zero
                Dim q As BigInteger = BigInteger.Zero
                For i As Integer = 0 To n - 1
                    Dim rx As BigInteger = xs(i) - xs(0)
                    Dim ry As BigInteger = ys(i) - ys(0)
                    tx += rx
                    ty += ry
                    q += rx * ry
                Next
                Return Scaled.FmtDec(Scaled.ScaledDiv((n * q) - (tx * ty), VarDen(n, k), sx + sy, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicCovariance, New Object() {xsIn, ysIn, kind, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>加重平均</summary>
        Public Shared Function WeightedMean(values As IList(Of String), weights As IList(Of String), digits As Long, mode As Long) As String
            Try
                Dim sx As Integer
                Dim sw As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, sx)
                Dim ws As List(Of BigInteger) = Scaled.ParseDlist(weights, sw)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If xs.Count <> ws.Count Then
                    Throw Fail.Invalid(Nothing, "件数が違います", StatsErrorCodes.CountMismatch)
                End If
                If ws.Any(Function(w As BigInteger) w.Sign < 0) Then
                    Throw Fail.Invalid(Nothing, "重みが負です", StatsErrorCodes.NegativeWeight)
                End If
                If xs.Count = 0 Then
                    Return Nothing
                End If
                Dim num As BigInteger = BigInteger.Zero
                For i As Integer = 0 To (xs.Count) - 1
                    num += xs(i) * ws(i)
                Next
                Dim tw As BigInteger = Sum(ws)
                If tw.IsZero Then
                    Return Nothing
                End If
                Return Scaled.FmtDec(Scaled.ScaledDiv(num, tw, sx, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicWeightedMean, New Object() {values, weights, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>平方根（整数の開平。浮動小数点を使わない）</summary>
        Public Shared Function Sqrt(value As String, digits As Long, mode As Long) As String
            Try
                Dim v As Dec = Scaled.ParseDec(value)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If v.M.Sign < 0 Then
                    Throw Fail.Invalid(Nothing, "負の値の平方根です", BizcoreErrorCodes.NegativeSqrt)
                End If
                Return Scaled.FmtDec(Scaled.SqrtRatioRound(v.M, Scaled.Pow10(v.Sc), d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicSqrt, New Object() {value, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>桁数をそろえる（端数処理）</summary>
        Public Shared Function Round(value As String, digits As Long, mode As Long) As String
            Try
                Dim v As Dec = Scaled.ParseDec(value)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If d >= v.Sc Then
                    Return Scaled.FmtDec(Scaled.Ck(v.M * Scaled.Pow10(d - v.Sc)), d)
                End If
                Return Scaled.FmtDec(Num.RoundDiv(v.M, Scaled.Pow10(v.Sc - d), m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicRound, New Object() {value, digits, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
