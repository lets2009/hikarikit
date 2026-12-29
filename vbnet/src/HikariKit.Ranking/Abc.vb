Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Ranking

    ''' <summary>ABC 分析（ranking.abc.*）</summary>
    Public NotInheritable Class Abc

        Private Sub New()
        End Sub

        Private Shared ReadOnly Known As String() = New String() {"a", "b", "edge", "digits", "mode"}

        ''' <summary>spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前</summary>
        Private Shared Function Pct2(sp As Spec, name As String) As BigInteger
            Dim d As Dec = Scaled.SDec(sp, name)
            If d.Sc > 2 Then
                Throw Fail.Invalid(name, "小数点以下は 2 桁までです", RankingErrorCodes.PercentTooManyDecimals)
            End If
            Return d.M * Num.Pow10(2 - d.Sc)
        End Function

        Private Shared Function Pct2Arg(s As String) As BigInteger
            Dim d As Dec = Scaled.ParseDec(s)
            If d.Sc > 2 Then
                Throw Fail.Invalid(Nothing, "小数点以下は 2 桁までです", RankingErrorCodes.PercentTooManyDecimals)
            End If
            Return d.M * Num.Pow10(2 - d.Sc)
        End Function

        ''' <summary>ABC 分類。spec は a・b（境目の %。必須）・edge（0/1）・digits・mode。結果は 順位・名前・金額・構成比・累積構成比・区分</summary>
        Public Shared Function Classify(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, Known, New String() {"a", "b"})
                Dim a100 As BigInteger = Pct2(sp, "a")
                Dim b100 As BigInteger = Pct2(sp, "b")
                If Not ((a100.Sign > 0) AndAlso (a100 < b100) AndAlso (b100 <= 10000)) Then
                    Throw Fail.Invalid("b", "境目は 0 < a < b <= 100 です", RankingErrorCodes.BadAbcBoundary)
                End If
                Dim edge As Long = sp.IntOr("edge", 0, 0, 1)
                Dim d As Integer = CInt(sp.IntOr("digits", 2, 0, Scaled.DigFrac))
                Dim m As Integer = CInt(sp.IntOr("mode", 1, 0, 3))
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Rank.ColDec(table, 1, S)
                For Each x As BigInteger In xs
                    If x.Sign < 0 Then
                        Throw Fail.Invalid(Nothing, "金額が負です", RankingErrorCodes.NegativeAmount)
                    End If
                Next
                Dim res As List(Of String()) = New List(Of String())()
                If table.Count = 0 Then
                    Return res
                End If
                Dim total As BigInteger = BigInteger.Zero
                For Each x As BigInteger In xs
                    total += x
                Next
                If total.IsZero Then
                    Throw Fail.Invalid(Nothing, "合計が 0 です", RankingErrorCodes.TotalZero)
                End If
                Dim idx As List(Of Integer) = Rank.OrderIdx(xs, 0)
                Dim cum As BigInteger = BigInteger.Zero
                Dim rk As Integer = 0
                For Each i As Integer In idx
                    rk += 1
                    Dim before As BigInteger = cum
                    cum += xs(i)
                    Dim rf As BigInteger = If(edge = 0, cum, before)
                    Dim lhs As BigInteger = rf * 10000
                    Dim cls As String = Nothing
                    If edge = 0 Then
                        cls = If(lhs <= (a100 * total), "A", (If(lhs <= (b100 * total), "B", "C")))
                    Else
                        cls = If(lhs < (a100 * total), "A", (If(lhs < (b100 * total), "B", "C")))
                    End If
                    Dim share As BigInteger = Scaled.ScaledDiv(xs(i) * 100, total, 0, d, m)
                    Dim cs As BigInteger = Scaled.ScaledDiv(cum * 100, total, 0, d, m)
                    res.Add(New String() {rk.ToString(System.Globalization.CultureInfo.InvariantCulture), table(i)(0), Scaled.FmtDec(xs(i), S), Scaled.FmtDec(share, d), Scaled.FmtDec(cs, d), cls})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcClassify, New Object() {table, spec})
                Throw
            End Try
        End Function

        ''' <summary>classify の結果を A・B・C ごとに集計する（件数・金額・構成比）。合計 0 なら null</summary>
        Public Shared Function Summary(result As IList(Of String()), digits As Long, mode As Long) As IList(Of String())
            Try
                Scaled.NeedRows(result.Count)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Rank.ColDec(result, 2, S)
                For Each r As String() In result
                    If (r.Length < 6) OrElse ((r(5) <> "A") AndAlso (r(5) <> "B") AndAlso (r(5) <> "C")) Then
                        Throw Fail.Invalid(Nothing, "classify の結果の形ではありません", RankingErrorCodes.BadClassifyResult)
                    End If
                Next
                Dim cnt As Dictionary(Of String, Integer) = New Dictionary(Of String, Integer)() From {{"A", 0}, {"B", 0}, {"C", 0}}
                Dim amt As Dictionary(Of String, BigInteger) = New Dictionary(Of String, BigInteger)() From {{"A", BigInteger.Zero}, {"B", BigInteger.Zero}, {"C", BigInteger.Zero}}
                Dim total As BigInteger = BigInteger.Zero
                For i As Integer = 0 To (result.Count) - 1
                    Dim c As String = result(i)(5)
                    cnt(c) += 1
                    amt(c) += xs(i)
                    total += xs(i)
                Next
                If total.IsZero Then
                    Return Nothing
                End If
                Dim res As List(Of String()) = New List(Of String())()
                For Each c As String In New String() {"A", "B", "C"}
                    res.Add(New String() {c, cnt(c).ToString(System.Globalization.CultureInfo.InvariantCulture), Scaled.FmtAns(amt(c), S), Scaled.FmtDec(Scaled.ScaledDiv(amt(c) * 100, total, 0, d, m), d)})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcSummary, New Object() {result, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>累積構成比が pct % に達するまでの件数（金額の大きい順）。合計 0 なら null</summary>
        Public Shared Function ParetoCount(values As IList(Of String), pct As String) As Integer?
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim p As BigInteger = Pct2Arg(pct)
                If Not ((p.Sign > 0) AndAlso (p <= 10000)) Then
                    Throw Fail.Invalid(Nothing, "累積構成比は 0 より大きく 100 以下です", RankingErrorCodes.BadParetoPercent)
                End If
                For Each x As BigInteger In xs
                    If x.Sign < 0 Then
                        Throw Fail.Invalid(Nothing, "金額が負です", RankingErrorCodes.NegativeAmount)
                    End If
                Next
                Dim total As BigInteger = BigInteger.Zero
                For Each x As BigInteger In xs
                    total += x
                Next
                If total.IsZero Then
                    Return Nothing
                End If
                Dim sorted As List(Of BigInteger) = New List(Of BigInteger)(xs)
                sorted.Sort(Function(a As BigInteger, b As BigInteger) b.CompareTo(a))
                Dim cum As BigInteger = BigInteger.Zero
                For k As Integer = 0 To (sorted.Count) - 1
                    cum += sorted(k)
                    If (cum * 10000) >= (p * total) Then
                        Return k + 1
                    End If
                Next
                Return xs.Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcParetoCount, New Object() {values, pct})
                Throw
            End Try
        End Function
    End Class

End Namespace
