Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Ratio

    ''' <summary>割合・伸び率（ratio.rate.*）。小数は文字列で受け渡す</summary>
    Public NotInheritable Class Rate

        Private Sub New()
        End Sub

        Private Shared ReadOnly Units As Integer() = New Integer() {100, 1000, 1}

        ''' <summary>(mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0</summary>
        Friend Shared Function DecRatio(mn As BigInteger, sn As Integer, md As BigInteger, sd As Integer, factor As BigInteger, d As Integer, mode As Integer) As BigInteger
            Dim num As BigInteger = mn * factor
            Dim den As BigInteger = md
            If den.Sign < 0 Then
                num = -num
                den = -den
            End If
            Return Scaled.DivRound(num, den, (d + sd) - sn, mode)
        End Function

        Friend Shared Function ColDec(rows As IList(Of String()), c As Integer, ByRef S As Integer) As List(Of BigInteger)
            Dim ps As List(Of Dec) = New List(Of Dec)()
            For Each r As String() In rows
                If r.Length <= c Then
                    Throw Fail.Invalid(Nothing, "行の列が足りません", RatioErrorCodes.RowTooShort)
                End If
                ps.Add(Scaled.ParseDec(r(c)))
            Next
            S = 0
            Dim res As List(Of BigInteger) = New List(Of BigInteger)()
            If ps.Count = 0 Then
                Return res
            End If
            For Each d As Dec In ps
                If d.Sc > S Then
                    S = d.Sc
                End If
            Next
            For Each d As Dec In ps
                res.Add(Scaled.Rescale(d.M, d.Sc, S))
            Next
            Return res
        End Function

        Friend Shared Function NeedFlag(v As Long) As Integer
            If (v < 0) OrElse (v > 1) Then
                Throw Fail.Invalid(Nothing, "0 か 1 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(v)
        End Function

        Private Shared Function AllDigits(s As String) As Boolean
            Return Num.IsAsciiDigits(s)
        End Function

        ''' <summary>期の書き方（年 YYYY か 年月 YYYY-MM）→ (種類, 番号)</summary>
        Private Shared Function SeriesKey(s As String) As Long()
            If (s.Length = 4) AndAlso AllDigits(s) Then
                Dim y As Long = Long.Parse(s, System.Globalization.CultureInfo.InvariantCulture)
                If y < 1 Then
                    Throw Fail.Range("0000 年は扱えません", RatioErrorCodes.YearZero)
                End If
                Return New Long() {0, y}
            End If
            If (s.Length = 7) AndAlso (s(4) = "-"c) AndAlso AllDigits(s.Substring(0, 4)) AndAlso AllDigits(s.Substring(5)) Then
                Dim y As Long = Long.Parse(s.Substring(0, 4), System.Globalization.CultureInfo.InvariantCulture)
                Dim mo As Long = Long.Parse(s.Substring(5), System.Globalization.CultureInfo.InvariantCulture)
                If (mo < 1) OrElse (mo > 12) Then
                    Throw Fail.Invalid(Nothing, "月が不正です", RatioErrorCodes.BadPeriodMonth)
                End If
                If y < 1 Then
                    Throw Fail.Range("0000 年は扱えません", RatioErrorCodes.YearZero)
                End If
                Return New Long() {1, ((y * 12) + mo) - 1}
            End If
            Throw Fail.Invalid(Nothing, "期の書き方が不正です", RatioErrorCodes.BadPeriodText)
        End Function

        ''' <summary>割合（unit 0: %・1: ‰・2: 倍）。分母が 0 なら null</summary>
        Public Shared Function Percent(numer As String, denom As String, unit As Long, digits As Long, mode As Long) As String
            Try
                Dim n As Dec = Scaled.ParseDec(numer)
                Dim dd As Dec = Scaled.ParseDec(denom)
                If (unit < 0) OrElse (unit > 2) Then
                    Throw Fail.Invalid(Nothing, "単位は 0〜2 です", ComErrorCodes.BadEnum)
                End If
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If dd.M.IsZero Then
                    Return Nothing
                End If
                Return Scaled.FmtDec(DecRatio(n.M, n.Sc, dd.M, dd.Sc, Units(CInt(unit)), d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRatePercent, New Object() {numer, denom, unit, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>構成比（%）。合計 0 なら null</summary>
        Public Shared Function Share(values As IList(Of String), digits As Long, mode As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim res As List(Of String) = New List(Of String)()
                If xs.Count = 0 Then
                    Return res
                End If
                Dim total As BigInteger = Sum(xs)
                If total.IsZero Then
                    Return Nothing
                End If
                For Each x As BigInteger In xs
                    res.Add(Scaled.FmtDec(DecRatio(x, S, total, S, 100, d, m), d))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateShare, New Object() {values, digits, mode})
                Throw
            End Try
        End Function

        Friend Shared Function Sum(xs As IEnumerable(Of BigInteger)) As BigInteger
            Dim t As BigInteger = BigInteger.Zero
            For Each x As BigInteger In xs
                t += x
            Next
            Return t
        End Function

        ''' <summary>構成比（%）を、合計がちょうど 100 になるように最大剰余法で配る。合計 0 なら null</summary>
        Public Shared Function ShareFit(values As IList(Of String), digits As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                For Each x As BigInteger In xs
                    If x.Sign < 0 Then
                        Throw Fail.Invalid(Nothing, "値が負です", RatioErrorCodes.NegativeValue)
                    End If
                Next
                Dim res As List(Of String) = New List(Of String)()
                If xs.Count = 0 Then
                    Return res
                End If
                Dim total As BigInteger = Sum(xs)
                If total.IsZero Then
                    Return Nothing
                End If
                Dim u As BigInteger = 100 * Scaled.Pow10(d)
                Dim fl As List(Of BigInteger) = New List(Of BigInteger)()
                Dim [rem] As List(Of BigInteger) = New List(Of BigInteger)()
                For Each x As BigInteger In xs
                    Dim r As BigInteger = Nothing
                    Dim q As BigInteger = BigInteger.DivRem(x * u, total, r)
                    fl.Add(q)
                    [rem].Add(r)
                Next
                Dim left As BigInteger = u - Sum(fl)
                Dim order As List(Of Integer) = New List(Of Integer)()
                Dim i As Integer = 0
                While i < xs.Count
                    order.Add(i)
                    i += 1
                End While
                order.Sort(Function(a As Integer, b As Integer) As Integer
                    Dim c As Integer = [rem](b).CompareTo([rem](a))
                    Return If(c <> 0, c, a.CompareTo(b))
                End Function)
                Dim j As Integer = 0
                While (j < order.Count) AndAlso (j < left)
                    fl(order(j)) += 1
                    j += 1
                End While
                For Each v As BigInteger In fl
                    res.Add(Scaled.FmtDec(v, d))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateShareFit, New Object() {values, digits})
                Throw
            End Try
        End Function

        ''' <summary>伸び率（%）。前期が 0 なら null</summary>
        Public Shared Function Growth(current As String, previous As String, digits As Long, mode As Long) As String
            Try
                Dim cu As Dec = Scaled.ParseDec(current)
                Dim pr As Dec = Scaled.ParseDec(previous)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim s As Integer = Math.Max(cu.Sc, pr.Sc)
                Dim c As BigInteger = Scaled.Rescale(cu.M, cu.Sc, s)
                Dim p As BigInteger = Scaled.Rescale(pr.M, pr.Sc, s)
                If p.IsZero Then
                    Return Nothing
                End If
                Return Scaled.FmtDec(DecRatio(c - p, s, BigInteger.Abs(p), s, 100, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateGrowth, New Object() {current, previous, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>達成率（%）。cap（上限。空文字は上限なし）。目標が 0 なら null</summary>
        Public Shared Function Achievement(actual As String, target As String, cap As String, digits As Long, mode As Long) As String
            Try
                Dim a As Dec = Scaled.ParseDec(actual)
                Dim t As Dec = Scaled.ParseDec(target)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim capv As BigInteger? = Nothing
                If Not String.Equals(cap, "") Then
                    Dim c As Dec = Scaled.ParseDec(cap)
                    If c.M.Sign < 0 Then
                        Throw Fail.Invalid(Nothing, "上限が負です", RatioErrorCodes.NegativeValue)
                    End If
                    capv = Scaled.DivRoundNock(c.M, 1, d - c.Sc, m)
                End If
                If (a.M.Sign < 0) OrElse (t.M.Sign < 0) Then
                    Throw Fail.Invalid(Nothing, "実績・目標が負です", RatioErrorCodes.NegativeValue)
                End If
                If t.M.IsZero Then
                    Return Nothing
                End If
                Dim v As BigInteger = DecRatio(a.M, a.Sc, t.M, t.Sc, 100, d, m)
                If capv.HasValue AndAlso (v > capv.Value) Then
                    v = capv.Value
                End If
                Return Scaled.FmtAns(v, d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateAchievement, New Object() {actual, target, cap, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>寄与度（%）。kind 0: 前期の合計に対して・1: 増減の合計に対して。分母 0 なら null</summary>
        Public Shared Function Contribution(current As IList(Of String), previous As IList(Of String), kind As Long, digits As Long, mode As Long) As IList(Of String)
            Try
                Dim sc As Integer
                Dim sp As Integer
                Dim cs As List(Of BigInteger) = Scaled.ParseDlist(current, sc)
                Dim ps As List(Of BigInteger) = Scaled.ParseDlist(previous, sp)
                Dim k As Integer = NeedFlag(kind)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                If cs.Count <> ps.Count Then
                    Throw Fail.Invalid(Nothing, "件数が違います", RatioErrorCodes.CountMismatch)
                End If
                Dim res As List(Of String) = New List(Of String)()
                If cs.Count = 0 Then
                    Return res
                End If
                Dim s As Integer = Math.Max(sc, sp)
                Dim cs2 As List(Of BigInteger) = Scaled.Realign(cs, sc, s)
                Dim ps2 As List(Of BigInteger) = Scaled.Realign(ps, sp, s)
                Dim [cAll] As BigInteger = Sum(cs2)
                Dim pAll As BigInteger = Sum(ps2)
                Dim den As BigInteger = If(k = 0, pAll, [cAll] - pAll)
                If den.IsZero Then
                    Return Nothing
                End If
                Dim i As Integer = 0
                While i < cs2.Count
                    res.Add(Scaled.FmtDec(DecRatio(cs2(i) - ps2(i), s, den, s, 100, d, m), d))
                    i += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateContribution, New Object() {current, previous, kind, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>前年同期比などの系列。表は 期・値（期は YYYY か YYYY-MM）。lag は何期前と比べるか（1〜1200）</summary>
        Public Shared Function SeriesChange(table As IList(Of String()), lag As Long, digits As Long, mode As Long) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                If (lag < 1) OrElse (lag > 1200) Then
                    Throw Fail.Invalid(Nothing, "期数は 1〜1200 です", RatioErrorCodes.BadLag)
                End If
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                For Each r As String() In table
                    If r.Length < 2 Then
                        Throw Fail.Invalid(Nothing, "行の列が足りません", RatioErrorCodes.RowTooShort)
                    End If
                Next
                Dim keys As List(Of Long()) = New List(Of Long())()
                For Each r As String() In table
                    keys.Add(SeriesKey(r(0)))
                Next
                Dim S As Integer
                Dim xs As List(Of BigInteger) = ColDec(table, 1, S)
                Dim res As List(Of String()) = New List(Of String())()
                If table.Count = 0 Then
                    Return res
                End If
                Dim kind0 As Long = keys(0)(0)
                For Each k As Long() In keys
                    If k(0) <> kind0 Then
                        Throw Fail.Invalid(Nothing, "期の書き方がそろっていません", RatioErrorCodes.PeriodStyleMixed)
                    End If
                Next
                Dim pos As Dictionary(Of Long, BigInteger) = New Dictionary(Of Long, BigInteger)()
                For i As Integer = 0 To (keys.Count) - 1
                    If pos.ContainsKey(keys(i)(1)) Then
                        Throw Fail.Invalid(Nothing, "同じ期が 2 回あります", RatioErrorCodes.DuplicatePeriod)
                    End If
                    pos(keys(i)(1)) = xs(i)
                Next
                Dim i_ As Integer = 0
                While i_ < table.Count
                    Dim x As BigInteger = xs(i_)
                    Dim bs As BigInteger = Nothing
                    If Not pos.TryGetValue(keys(i_)(1) - lag, bs) Then
                        res.Add(New String() {table(i_)(0), Scaled.FmtDec(x, S), "", "", ""})
                    ElseIf bs.IsZero Then
                        res.Add(New String() {table(i_)(0), Scaled.FmtDec(x, S), Scaled.FmtDec(bs, S), "", ""})
                    Else
                        Dim ratio As BigInteger = DecRatio(x, S, bs, S, 100, d, m)
                        Dim growth As BigInteger = DecRatio(x - bs, S, BigInteger.Abs(bs), S, 100, d, m)
                        res.Add(New String() {table(i_)(0), Scaled.FmtDec(x, S), Scaled.FmtDec(bs, S), Scaled.FmtDec(ratio, d), Scaled.FmtDec(growth, d)})
                    End If
                    i_ += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RatioErrorCodes.LookRateSeriesChange, New Object() {table, lag, digits, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
