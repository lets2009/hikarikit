Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Allocate

    ''' <summary>加重平均の単価・在庫単価（移動平均法・総平均法）。数量は小数点以下 3 桁まで（内部は 1000 倍の整数）</summary>
    Public NotInheritable Class Average

        Private Sub New()
        End Sub

        Private Const QtyScale As Integer = 3

        Private NotInheritable Class Row
            Public Kind As Char
            Public Q As BigInteger
            Public A As BigInteger
        End Class

        Private Shared Function Qty(cell As String) As BigInteger
            Dim s As Integer
            Dim q As BigInteger = AllocCore.ParseDec(cell, s)
            If s > QtyScale Then Throw Fail.Invalid(Nothing, "数量は小数点以下 3 桁までです", AllocateErrorCodes.QtyTooManyDecimals)
            q *= Num.Pow10(QtyScale - s)
            If q.Sign < 0 Then Throw Fail.Invalid(Nothing, "数量が負です", AllocateErrorCodes.NegativeValue)
            Return q
        End Function

        Private Shared Function Amt(cell As String) As BigInteger
            Dim s As Integer
            Dim a As BigInteger = AllocCore.ParseDec(cell, s)
            If s <> 0 OrElse a.Sign < 0 Then Throw Fail.Invalid(Nothing, "金額は 0 以上の整数です", AllocateErrorCodes.AmountNotNonnegInteger)
            Return a
        End Function

        Private Shared Function ReadRows(rows As IList(Of String()), onlyIn As Boolean) As List(Of Row)
            If rows.Count = 0 Then Throw Fail.Invalid(Nothing, "表が空です", AllocateErrorCodes.TableEmpty)
            Dim outl As New List(Of Row)()
            For Each r As String() In rows
                If r.Length = 3 AndAlso r(0) = "I" Then
                    Dim q As BigInteger = Qty(r(1))
                    Dim a As BigInteger = Amt(r(2))
                    If q.Sign <= 0 Then Throw Fail.Invalid(Nothing, "数量が 0 以下です", AllocateErrorCodes.QtyNotPositive)
                    Dim nr As New Row()
                    nr.Kind = "I"c
                    nr.Q = q
                    nr.A = a
                    outl.Add(nr)
                ElseIf r.Length = 2 AndAlso r(0) = "O" AndAlso Not onlyIn Then
                    Dim q As BigInteger = Qty(r(1))
                    If q.Sign <= 0 Then Throw Fail.Invalid(Nothing, "数量が 0 以下です", AllocateErrorCodes.QtyNotPositive)
                    Dim nr As New Row()
                    nr.Kind = "O"c
                    nr.Q = q
                    nr.A = BigInteger.Zero
                    outl.Add(nr)
                Else
                    Throw Fail.Invalid(Nothing, "受払の行の形が不正です", AllocateErrorCodes.BadLedgerRow)
                End If
            Next
            Return outl
        End Function

        Private Shared Function PriceOf(a As BigInteger, q As BigInteger, ps As Integer, mode As Integer) As BigInteger
            Return If(q.Sign > 0, Num.RoundDiv(a * Num.Pow10(ps + QtyScale), q, mode), BigInteger.Zero)
        End Function

        Private Shared Function Pay(qOut As BigInteger, qAll As BigInteger, aAll As BigInteger, price As BigInteger, ps As Integer, mode As Integer) As BigInteger
            If qOut = qAll Then Return aAll
            Return BigInteger.Min(aAll, Num.RoundDiv(qOut * price, Num.Pow10(ps + QtyScale), mode))
        End Function

        ''' <summary>Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。途中は 128 ビットを超えるので多倍長で計算する</summary>
        Public Shared Function Weighted(prices As IList(Of String), quantities As IList(Of String), scale As Integer, rounding As Integer) As String
            Try
                AllocCore.CheckEnum(rounding, 4)
                Dim fp As Integer() = Nothing
                Dim fq As Integer() = Nothing
                Dim pr As BigInteger() = AllocCore.ParseDecList(prices, fp, 12, 6)
                Dim qs As BigInteger() = AllocCore.ParseDecList(quantities, fq, 12, 6)
                If pr.Length = 0 OrElse pr.Length <> qs.Length OrElse scale < 0 OrElse scale > 6 Then Throw Fail.Invalid(Nothing, "件数・桁数が不正です", AllocateErrorCodes.WeightedArgsInvalid)
                For Each p0 As BigInteger In pr
                    If p0.Sign < 0 Then Throw Fail.Invalid(Nothing, "負の単価・数量です", AllocateErrorCodes.NegativeValue)
                Next
                For Each q0 As BigInteger In qs
                    If q0.Sign < 0 Then Throw Fail.Invalid(Nothing, "負の単価・数量です", AllocateErrorCodes.NegativeValue)
                Next
                Dim sp As Integer = 0
                Dim sq As Integer = 0
                For Each s0 As Integer In fp
                    If s0 > sp Then sp = s0
                Next
                For Each s1 As Integer In fq
                    If s1 > sq Then sq = s1
                Next
                Dim sumQ As BigInteger = BigInteger.Zero
                Dim numer As BigInteger = BigInteger.Zero
                For i As Integer = 0 To pr.Length - 1
                    Dim p As BigInteger = pr(i) * Num.Pow10(sp - fp(i))
                    Dim q As BigInteger = qs(i) * Num.Pow10(sq - fq(i))
                    sumQ += q
                    numer += p * q
                Next
                If sumQ.IsZero Then Throw Fail.Invalid(Nothing, "数量の合計が 0 です", AllocateErrorCodes.QtyTotalZero)
                Return AllocCore.FmtDecChecked(Num.RoundDiv(numer * Num.Pow10(scale), sumQ * Num.Pow10(sp), rounding), scale)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageWeighted, New Object() {prices, quantities, scale, rounding})
                Throw
            End Try
        End Function

        ''' <summary>移動平均法の在庫の推移。rows は ["I", 数量, 受入金額]・["O", 数量] の表。各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）</summary>
        Public Shared Function Moving(rows As IList(Of String()), priceScale As Integer, rounding As Integer) As List(Of String())
            Try
                AllocCore.CheckEnum(rounding, 4)
                AllocCore.NeedItems(rows)
                Dim ps As Integer = priceScale
                If ps < 0 OrElse ps > 6 Then Throw Fail.Invalid(Nothing, "平均単価の桁数が不正です", AllocateErrorCodes.PriceScaleOutOfRange)
                Dim rs As List(Of Row) = ReadRows(rows, False)
                Dim qa As BigInteger = BigInteger.Zero
                Dim aa As BigInteger = BigInteger.Zero
                Dim price As BigInteger = BigInteger.Zero
                Dim outl As New List(Of String())()
                For Each r As Row In rs
                    Dim payv As BigInteger = BigInteger.Zero
                    If r.Kind = "I"c Then
                        qa += r.Q
                        aa += r.A
                        price = PriceOf(aa, qa, ps, rounding)
                    Else
                        If r.Q > qa Then Throw Fail.Invalid(Nothing, "在庫より多い払出です", AllocateErrorCodes.IssueMoreThanStock)
                        payv = Pay(r.Q, qa, aa, price, ps, rounding)
                        qa -= r.Q
                        aa -= payv
                        If qa.IsZero Then price = BigInteger.Zero
                    End If
                    If qa >= AllocCore.AmountLimit OrElse aa >= AllocCore.AmountLimit OrElse price >= AllocCore.FixedLimit Then
                        Throw Fail.Range("在庫が範囲の外です", AllocateErrorCodes.StockOutOfRange)
                    End If
                    outl.Add(New String() {Decimals.Format(qa, QtyScale), Num.Str(aa), Decimals.Format(price, ps), Num.Str(payv)})
                Next
                Return outl
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageMoving, New Object() {rows, priceScale, rounding})
                Throw
            End Try
        End Function

        ''' <summary>総平均法。rows は ["I", 数量, 金額] の表（期首の繰越も I）。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）</summary>
        Public Shared Function Total(rows As IList(Of String()), issueQty As String, priceScale As Integer, rounding As Integer) As List(Of String)
            Try
                AllocCore.CheckEnum(rounding, 4)
                AllocCore.NeedItems(rows)
                Dim isc As Integer
                Dim iq As BigInteger = AllocCore.ParseDec(issueQty, isc)
                Dim ps As Integer = priceScale
                If ps < 0 OrElse ps > 6 Then Throw Fail.Invalid(Nothing, "平均単価の桁数が不正です", AllocateErrorCodes.PriceScaleOutOfRange)
                Dim rs As List(Of Row) = ReadRows(rows, True)
                If isc > QtyScale OrElse iq.Sign < 0 Then Throw Fail.Invalid(Nothing, "払出数量が不正です", AllocateErrorCodes.IssueQtyInvalid)
                iq *= Num.Pow10(QtyScale - isc)
                Dim qa As BigInteger = BigInteger.Zero
                Dim aa As BigInteger = BigInteger.Zero
                For Each r As Row In rs
                    qa += r.Q
                    aa += r.A
                Next
                If iq > qa Then Throw Fail.Invalid(Nothing, "払出数量が在庫より多いです", AllocateErrorCodes.IssueMoreThanStock)
                If qa >= AllocCore.AmountLimit OrElse aa >= AllocCore.AmountLimit Then Throw Fail.Range("在庫が範囲の外です", AllocateErrorCodes.StockOutOfRange)
                Dim price As BigInteger = PriceOf(aa, qa, ps, rounding)
                Dim payv As BigInteger = If(iq.Sign > 0, Pay(iq, qa, aa, price, ps, rounding), BigInteger.Zero)
                Return New List(Of String)(New String() {AllocCore.FmtDecChecked(price, ps), Num.Str(payv), Decimals.Format(qa - iq, QtyScale), Num.Str(aa - payv)})
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageTotal, New Object() {rows, issueQty, priceScale, rounding})
                Throw
            End Try
        End Function
    End Class

End Namespace
