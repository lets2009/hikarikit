Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Globalization

Namespace MileageTechno.HikariKit.Money

    ''' <summary>
    ''' 消費税と端数処理。すべて Long（円）で計算し、Decimal・Double は使わない。
    ''' 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は <see cref="HikariKitMoneyException"/>。
    ''' </summary>
    Public NotInheritable Class Tax

        Private Sub New()
        End Sub

        ''' <summary>扱う金額の絶対値の上限（この値未満）</summary>
        Public Const Limit As Long = 1000000000000000L

        ''' <summary>端数処理の番号（0〜3）から <see cref="Rounding"/> を得る。範囲外は例外</summary>
        Public Shared Function RoundingOfCode(code As Integer) As Rounding
            If code < 0 OrElse code > 3 Then
                Throw New HikariKitMoneyException("端数処理の番号が不正です: " & code.ToString(CultureInfo.InvariantCulture), ComErrorCodes.BadEnum)
            End If
            Return CType(code, Rounding)
        End Function

        ''' <summary>numerator / denominator を端数処理して整数にする（denominator は正）</summary>
        Public Shared Function Round(numerator As Long, denominator As Long, mode As Rounding) As Long
            Try
                If denominator <= 0 Then
                    Throw New HikariKitMoneyException("割る数は正にしてください", MoneyErrorCodes.DenominatorNotPositive)
                End If
                If numerator = Long.MinValue Then
                    Throw New HikariKitMoneyException("範囲外です", ComErrorCodes.Int64Min)
                End If
                Dim a As Long = If(numerator < 0, -numerator, numerator)
                Dim q As Long = a \ denominator
                Dim r As Long = a Mod denominator
                Dim up As Boolean
                Select Case mode
                    Case Rounding.Down
                        up = False
                    Case Rounding.Up
                        up = r > 0
                    Case Rounding.HalfUp
                        up = r >= denominator - r ' 2r >= d（桁あふれしない書き方）
                    Case Rounding.HalfEven
                        up = r > denominator - r OrElse (r = denominator - r AndAlso q Mod 2 = 1)
                    Case Else
                        Throw New HikariKitMoneyException("端数処理の指定が不正です: " & CInt(mode).ToString(CultureInfo.InvariantCulture), ComErrorCodes.BadEnum)
                End Select
                Dim v As Long = If(up, q + 1, q)
                Return If(numerator < 0, -v, v)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxRound, New Object() {numerator, denominator, mode})
                Throw
            End Try
        End Function

        ''' <summary>税抜金額の消費税（外税）</summary>
        Public Shared Function TaxOfNet(net As Long, rate As Integer, mode As Rounding) As Long
            Try
                CheckAmount(net)
                CheckRate(rate)
                Return Round(net * rate, 100, mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxTaxOfNet, New Object() {net, rate, mode})
                Throw
            End Try
        End Function

        ''' <summary>税抜 → 税込</summary>
        Public Shared Function GrossOfNet(net As Long, rate As Integer, mode As Rounding) As Long
            Try
                Return net + TaxOfNet(net, rate, mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxGrossOfNet, New Object() {net, rate, mode})
                Throw
            End Try
        End Function

        ''' <summary>税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値</summary>
        Public Shared Function TaxInGross(gross As Long, rate As Integer, mode As Rounding) As Long
            Try
                CheckAmount(gross)
                CheckRate(rate)
                Return Round(gross * rate, 100 + rate, mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxTaxInGross, New Object() {gross, rate, mode})
                Throw
            End Try
        End Function

        ''' <summary>税込 → 税抜</summary>
        Public Shared Function NetOfGross(gross As Long, rate As Integer, mode As Rounding) As Long
            Try
                Return gross - TaxInGross(gross, rate, mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxNetOfGross, New Object() {gross, rate, mode})
                Throw
            End Try
        End Function

        ' ---- インボイス ------------------------------------------------------

        ''' <summary>明細 1 行（税率と金額）</summary>
        Public NotInheritable Class Line

            ''' <summary>明細を作る</summary>
            Public Sub New(rate As Integer, amount As Long)
                _Rate = rate
                _Amount = amount
            End Sub

            Private ReadOnly _Rate As Integer
            Private ReadOnly _Amount As Long

            ''' <summary>税率（%）</summary>
            Public ReadOnly Property Rate As Integer
                Get
                    Return _Rate
                End Get
            End Property

            ''' <summary>金額</summary>
            Public ReadOnly Property Amount As Long
                Get
                    Return _Amount
                End Get
            End Property
        End Class

        ''' <summary>税率ごとの合計</summary>
        Public NotInheritable Class RateTotal

            Friend Sub New(rate As Integer, net As Long, tax As Long, gross As Long)
                _Rate = rate
                _Net = net
                _Tax = tax
                _Gross = gross
            End Sub

            Private ReadOnly _Rate As Integer
            Private ReadOnly _Net As Long
            Private ReadOnly _Tax As Long
            Private ReadOnly _Gross As Long

            ''' <summary>税率（%）</summary>
            Public ReadOnly Property Rate As Integer
                Get
                    Return _Rate
                End Get
            End Property

            ''' <summary>税抜の合計</summary>
            Public ReadOnly Property Net As Long
                Get
                    Return _Net
                End Get
            End Property

            ''' <summary>消費税</summary>
            Public ReadOnly Property Tax As Long
                Get
                    Return _Tax
                End Get
            End Property

            ''' <summary>税込の合計</summary>
            Public ReadOnly Property Gross As Long
                Get
                    Return _Gross
                End Get
            End Property
        End Class

        ''' <summary>
        ''' インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
        ''' </summary>
        ''' <param name="lines">明細（税率と金額）</param>
        ''' <param name="inclusive">True なら明細の金額は税込、False なら税抜</param>
        ''' <param name="mode">端数処理</param>
        ''' <returns>税率の大きい順の合計（10% → 8% → …）</returns>
        Public Shared Function Invoice(lines As IEnumerable(Of Line), inclusive As Boolean, mode As Rounding) As IList(Of RateTotal)
            Try
                ' 1 行 1,000 兆円未満なので 9,000 行まではあふれない
                Dim totals As New SortedDictionary(Of Integer, Long)(Comparer(Of Integer).Create(Function(x As Integer, y As Integer) y.CompareTo(x)))
                For Each l As Line In lines
                    CheckAmount(l.Amount)
                    CheckRate(l.Rate)
                    Dim cur As Long = 0
                    totals.TryGetValue(l.Rate, cur)
                    totals(l.Rate) = cur + l.Amount
                Next
                Dim result As New List(Of RateTotal)()
                For Each e As KeyValuePair(Of Integer, Long) In totals
                    Dim rate As Integer = e.Key
                    Dim t As Long = e.Value
                    If inclusive Then
                        Dim tx As Long = TaxInGross(t, rate, mode)
                        result.Add(New RateTotal(rate, t - tx, tx, t))
                    Else
                        Dim tx As Long = TaxOfNet(t, rate, mode)
                        result.Add(New RateTotal(rate, t, tx, t + tx))
                    End If
                Next
                Return result
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxInvoice, New Object() {lines, inclusive, mode})
                Throw
            End Try
        End Function

        Friend Shared Sub CheckAmount(a As Long)
            If a <= -Limit OrElse a >= Limit Then
                Throw New HikariKitMoneyException("金額が範囲外です（絶対値 1,000 兆円未満）", MoneyErrorCodes.AmountOutOfRange)
            End If
        End Sub

        Friend Shared Sub CheckRate(rate As Integer)
            If rate < 0 OrElse rate > 100 Then
                Throw New HikariKitMoneyException("税率が範囲外です（0〜100）", MoneyErrorCodes.RateOutOfRange)
            End If
        End Sub
    End Class

End Namespace
