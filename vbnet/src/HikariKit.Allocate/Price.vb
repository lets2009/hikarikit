Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Allocate

    ''' <summary>単価・掛け率・値引き・利益率・値入率。金額は整数（円）。小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE）。端数処理は一度だけ</summary>
    Public NotInheritable Class Price

        Private Sub New()
        End Sub

        ''' <summary>単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型</summary>
        Public Shared Function LineTotal(unitPrice As String, quantity As String, rounding As Integer) As Long
            Try
                AllocCore.CheckEnum(rounding, 4)
                Dim sp As Integer
                Dim sq As Integer
                Dim p As BigInteger = AllocCore.ParseDec(unitPrice, sp)
                Dim q As BigInteger = AllocCore.ParseDec(quantity, sq)
                Return CLng(AllocCore.AmountOk(Num.RoundDiv(p * q, Num.Pow10(sp + sq), rounding)))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceLineTotal, New Object() {unitPrice, quantity, rounding})
                Throw
            End Try
        End Function

        ''' <summary>金額 × 掛け率（% の小数。7 掛けは 70）。rate は 0 以上、負は !INVALID</summary>
        Public Shared Function ApplyRate(amount As Long, rate As String, rounding As Integer) As Long
            Try
                AllocCore.CheckEnum(rounding, 4)
                Num.CheckLongArg(amount)
                Dim s As Integer
                Dim r As BigInteger = AllocCore.ParseDec(rate, s)
                If r.Sign < 0 Then Throw Fail.Invalid(Nothing, "掛け率が負です", AllocateErrorCodes.NegativeValue)
                AllocCore.AmountOk(amount)
                Return CLng(AllocCore.AmountOk(Num.RoundDiv(amount * r, 100 * Num.Pow10(s), rounding)))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceApplyRate, New Object() {amount, rate, rounding})
                Throw
            End Try
        End Function

        ''' <summary>値引き後の金額。kind 0 率（0〜100）・kind 1 額（整数で 0〜金額）</summary>
        Public Shared Function Discount(amount As Long, kind As Integer, value As String, rounding As Integer) As Long
            Try
                AllocCore.CheckEnum(kind, 2)
                AllocCore.CheckEnum(rounding, 4)
                Num.CheckLongArg(amount)
                Dim s As Integer
                Dim v As BigInteger = AllocCore.ParseDec(value, s)
                If amount < 0 OrElse v.Sign < 0 Then Throw Fail.Invalid(Nothing, "金額・値が負です", AllocateErrorCodes.NegativeValue)
                Dim haveD As Boolean = False
                Dim d As BigInteger = BigInteger.Zero
                If kind = 0 Then
                    If v > 100 * Num.Pow10(s) Then Throw Fail.Invalid(Nothing, "率が 100 を超えています", AllocateErrorCodes.DiscountRateOver100)
                Else
                    If s <> 0 OrElse v > amount Then Throw Fail.Invalid(Nothing, "値引きの額が不正です", AllocateErrorCodes.DiscountAmountInvalid)
                    d = v
                    haveD = True
                End If
                AllocCore.AmountOk(amount)
                If Not haveD Then d = Num.RoundDiv(amount * v, 100 * Num.Pow10(s), rounding)
                Return CLng(amount - d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceDiscount, New Object() {amount, kind, value, rounding})
                Throw
            End Try
        End Function

        ''' <summary>利益率（%）→ 値入率（%）。利益率 100 以上は !INVALID（負は可）。結果は小数点以下 scale 桁（0〜9）の文字列</summary>
        Public Shared Function MarginToMarkup(margin As String, scale As Integer, rounding As Integer) As String
            Try
                AllocCore.CheckEnum(rounding, 4)
                Dim s As Integer
                Dim m As BigInteger = AllocCore.ParseDec(margin, s)
                If scale < 0 OrElse scale > 9 OrElse m >= 100 * Num.Pow10(s) Then Throw Fail.Invalid(Nothing, "桁数・利益率が不正です", AllocateErrorCodes.MarginInvalid)
                Return AllocCore.FmtDecChecked(Num.RoundDiv(100 * m * Num.Pow10(scale), 100 * Num.Pow10(s) - m, rounding), scale)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceMarginToMarkup, New Object() {margin, scale, rounding})
                Throw
            End Try
        End Function

        ''' <summary>値入率（%）→ 利益率（%）。値入率が −100 以下は !INVALID</summary>
        Public Shared Function MarkupToMargin(markup As String, scale As Integer, rounding As Integer) As String
            Try
                AllocCore.CheckEnum(rounding, 4)
                Dim s As Integer
                Dim u As BigInteger = AllocCore.ParseDec(markup, s)
                If scale < 0 OrElse scale > 9 OrElse 100 * Num.Pow10(s) + u <= 0 Then Throw Fail.Invalid(Nothing, "桁数・値入率が不正です", AllocateErrorCodes.MarkupInvalid)
                Return AllocCore.FmtDecChecked(Num.RoundDiv(100 * u * Num.Pow10(scale), 100 * Num.Pow10(s) + u, rounding), scale)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceMarkupToMargin, New Object() {markup, scale, rounding})
                Throw
            End Try
        End Function

        ''' <summary>原価 → 売価。kind 0 利益率（100 以上は !INVALID）・kind 1 値入率（−100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満</summary>
        Public Shared Function PriceFromCost(cost As Long, kind As Integer, percent As String, rounding As Integer) As Long
            Try
                AllocCore.CheckEnum(kind, 2)
                AllocCore.CheckEnum(rounding, 4)
                Num.CheckLongArg(cost)
                Dim s As Integer
                Dim p As BigInteger = AllocCore.ParseDec(percent, s)
                Dim one As BigInteger = 100 * Num.Pow10(s)
                If cost < 0 Then Throw Fail.Invalid(Nothing, "原価が負です", AllocateErrorCodes.NegativeValue)
                If kind = 0 AndAlso p >= one Then Throw Fail.Invalid(Nothing, "利益率が 100 以上です", AllocateErrorCodes.MarginInvalid)
                If kind = 1 AndAlso one + p <= 0 Then Throw Fail.Invalid(Nothing, "値入率が −100 以下です", AllocateErrorCodes.MarkupInvalid)
                AllocCore.AmountOk(cost)
                Dim v As BigInteger
                If kind = 0 Then
                    v = Num.RoundDiv(New BigInteger(cost) * one, one - p, rounding)
                Else
                    v = Num.RoundDiv(New BigInteger(cost) * (one + p), one, rounding)
                End If
                Return CLng(AllocCore.AmountOk(v))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookPricePriceFromCost, New Object() {cost, kind, percent, rounding})
                Throw
            End Try
        End Function
    End Class

End Namespace
