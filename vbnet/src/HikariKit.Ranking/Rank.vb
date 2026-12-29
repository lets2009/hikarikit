Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Ranking

    ''' <summary>順位づけ（ranking.rank.*）。小数は文字列で受け渡す</summary>
    Public NotInheritable Class Rank

        Private Sub New()
        End Sub

        ''' <summary>表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID</summary>
        Friend Shared Function ColDec(rows As IList(Of String()), c As Integer, ByRef S As Integer) As List(Of BigInteger)
            Dim ps As List(Of Dec) = New List(Of Dec)()
            For Each r As String() In rows
                If r.Length <= c Then
                    Throw Fail.Invalid(Nothing, "行の列が足りません", RankingErrorCodes.RowTooShort)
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

        Friend Shared Function Need01(v As Long) As Integer
            If (v < 0) OrElse (v > 1) Then
                Throw Fail.Invalid(Nothing, "0 か 1 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(v)
        End Function

        Private Shared Function NeedTies(v As Long) As Integer
            If (v < 0) OrElse (v > 3) Then
                Throw Fail.Invalid(Nothing, "同順位の付け方は 0〜3 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(v)
        End Function

        ''' <summary>順位づけの並び（順位 1 が先頭）。同じ値は入力の順</summary>
        Friend Shared Function OrderIdx(xs As IList(Of BigInteger), order As Integer) As List(Of Integer)
            Dim idx As List(Of Integer) = New List(Of Integer)()
            Dim i As Integer = 0
            While i < xs.Count
                idx.Add(i)
                i += 1
            End While
            If order = 0 Then
                idx.Sort(Function(a As Integer, b As Integer) As Integer
                    Dim c As Integer = xs(b).CompareTo(xs(a))
                    Return If(c <> 0, c, a.CompareTo(b))
                End Function)
            Else
                idx.Sort(Function(a As Integer, b As Integer) As Integer
                    Dim c As Integer = xs(a).CompareTo(xs(b))
                    Return If(c <> 0, c, a.CompareTo(b))
                End Function)
            End If
            Return idx
        End Function

        ''' <summary>各要素の順位（文字列）を入力の順に返す</summary>
        Private Shared Function Ranks(xs As IList(Of BigInteger), order As Integer, ties As Integer, ByRef idxOut As List(Of Integer)) As String()
            Dim idx As List(Of Integer) = OrderIdx(xs, order)
            Dim outp As String() = New String((xs.Count) - 1) {}
            Dim pos As Integer = 0
            Dim dense As Integer = 0
            While pos < idx.Count
                Dim q As Integer = pos
                While (q < idx.Count) AndAlso (xs(idx(q)) = xs(idx(pos)))
                    q += 1
                End While
                dense += 1
                Dim k As Integer = q - pos
                For t As Integer = pos To q - 1
                    Dim r As String = Nothing
                    If ties = 0 Then
                        r = (pos + 1).ToString(System.Globalization.CultureInfo.InvariantCulture)
                    ElseIf ties = 1 Then
                        r = dense.ToString(System.Globalization.CultureInfo.InvariantCulture)
                    ElseIf ties = 2 Then
                        Dim v2 As Long = ((2L * (pos + 1)) + k) - 1
                        r = ((v2 \ 2).ToString(System.Globalization.CultureInfo.InvariantCulture) & ".") & (If((v2 Mod 2) <> 0, "5", "0"))
                    Else
                        r = (t + 1).ToString(System.Globalization.CultureInfo.InvariantCulture)
                    End If
                    outp(idx(t)) = r
                Next
                pos = q
            End While
            idxOut = idx
            Return outp
        End Function

        ''' <summary>n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0)</summary>
        Private Shared Function Ss(xs As IList(Of BigInteger), ByRef tt As BigInteger) As BigInteger
            Dim n As Integer = xs.Count
            Dim t As BigInteger = BigInteger.Zero
            Dim q As BigInteger = BigInteger.Zero
            For Each x As BigInteger In xs
                Dim r As BigInteger = x - xs(0)
                t += r
                q += r * r
            Next
            tt = t
            Return (n * q) - (t * t)
        End Function

        ''' <summary>順位（入力の順に返す）。order 0: 大きい順・1: 小さい順。ties 0: 競技順位・1: 密な順位・2: 平均順位・3: 入力順</summary>
        Public Shared Function RankOf(values As IList(Of String), order As Long, ties As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim o As Integer = Need01(order)
                Dim t As Integer = NeedTies(ties)
                Dim idx As List(Of Integer) = Nothing
                Return Ranks(xs, o, t, idx)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookRankRank, New Object() {values, order, ties})
                Throw
            End Try
        End Function

        ''' <summary>表（名前・値）に順位を付けて、順位の順に返す</summary>
        Public Shared Function RankTable(table As IList(Of String()), order As Long, ties As Long) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim o As Integer = Need01(order)
                Dim t As Integer = NeedTies(ties)
                Dim S As Integer
                Dim xs As List(Of BigInteger) = ColDec(table, 1, S)
                Dim idx As List(Of Integer) = Nothing
                Dim rk As String() = Ranks(xs, o, t, idx)
                Dim res As List(Of String()) = New List(Of String())()
                For Each i As Integer In idx
                    res.Add(New String() {table(i)(0), table(i)(1), rk(i)})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookRankRankTable, New Object() {table, order, ties})
                Throw
            End Try
        End Function

        ''' <summary>上位 n 件（withTies なら同順位を含める）</summary>
        Public Shared Function TopN(table As IList(Of String()), n As Long, order As Long, withTies As Boolean) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                If n < 0 Then
                    Throw Fail.Invalid(Nothing, "件数が負です", RankingErrorCodes.TopNNegative)
                End If
                If n > Scaled.NMax Then
                    Throw Fail.Range("件数が多すぎます", RankingErrorCodes.TopNTooLarge)
                End If
                Dim o As Integer = Need01(order)
                Dim S As Integer
                Dim xs As List(Of BigInteger) = ColDec(table, 1, S)
                Dim idx As List(Of Integer) = Nothing
                Dim rk As String() = Ranks(xs, o, 0, idx)
                Dim res As List(Of String()) = New List(Of String())()
                If (n = 0) OrElse (table.Count = 0) Then
                    Return res
                End If
                Dim cut As Integer = CInt(Math.Min(n, idx.Count))
                If withTies Then
                    While (cut < idx.Count) AndAlso (xs(idx(cut)) = xs(idx(cut - 1)))
                        cut += 1
                    End While
                End If
                For j As Integer = 0 To cut - 1
                    res.Add(New String() {rk(idx(j)), table(idx(j))(0), table(idx(j))(1)})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookRankTopN, New Object() {table, n, order, withTies})
                Throw
            End Try
        End Function

        ''' <summary>百分位順位（値より小さい要素の割合 %）。値が一覧に無い・2 件未満は null</summary>
        Public Shared Function PercentRank(values As IList(Of String), value As String, digits As Long, mode As Long) As String
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim v As Dec = Scaled.ParseDec(value)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim S2 As Integer = Math.Max(S, v.Sc)
                Dim xs2 As List(Of BigInteger) = Scaled.Realign(xs, S, S2)
                Dim v2 As BigInteger = Scaled.Rescale(v.M, v.Sc, S2)
                Dim n As Integer = xs2.Count
                If (n < 2) OrElse (Not xs2.Contains(v2)) Then
                    Return Nothing
                End If
                Dim less As Integer = 0
                For Each x As BigInteger In xs2
                    If x < v2 Then
                        less += 1
                    End If
                Next
                Return Scaled.FmtDec(Scaled.ScaledDiv(CType(less, BigInteger) * 100, n - 1, 0, d, m), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookRankPercentRank, New Object() {values, value, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>偏差値（平均 50・標準偏差 10。母集団）</summary>
        Public Shared Function DeviationScore(values As IList(Of String), digits As Long, mode As Long) As IList(Of String)
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim d As Integer = Scaled.PDigits(digits)
                Dim m As Integer = Scaled.PMode(mode)
                Dim n As Integer = xs.Count
                Dim res As List(Of String) = New List(Of String)()
                If n = 0 Then
                    Return res
                End If
                Dim tt As BigInteger = Nothing
                Dim w As BigInteger = Ss(xs, tt)
                Dim bas As BigInteger = 50 * Scaled.Pow10(d)
                For Each x As BigInteger In xs
                    If w.IsZero Then
                        res.Add(Scaled.FmtDec(bas, d))
                        Continue For
                    End If
                    Dim dev As BigInteger = (n * (x - xs(0))) - tt
                    Dim v As BigInteger = Scaled.SqrtRatioRound(dev * dev, w, d + 1, m)
                    res.Add(Scaled.FmtAns(bas + (If(dev.Sign < 0, -v, v)), d))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, RankingErrorCodes.LookRankDeviationScore, New Object() {values, digits, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
