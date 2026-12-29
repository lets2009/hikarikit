Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Money

Namespace MileageTechno.HikariKit.Allocate

    ''' <summary>按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）</summary>
    Public NotInheritable Class Split

        Private Sub New()
        End Sub

        Private Const RemainderModes As Integer = 4

        Private Shared Function SplitAbs(total As BigInteger, w As IList(Of Long), mode As Integer) As List(Of BigInteger)
            Dim s As BigInteger = AllocCore.Sum(w)
            Dim n As Integer = w.Count
            Dim pos As New List(Of Integer)()
            For i As Integer = 0 To n - 1
                If w(i) > 0 Then pos.Add(i)
            Next
            Dim shares As New List(Of BigInteger)()
            If mode = 3 Then
                Dim sum3 As BigInteger = BigInteger.Zero
                For i As Integer = 0 To n - 1
                    Dim v As BigInteger = Num.RoundDiv(total * w(i), s, 1)
                    shares.Add(v)
                    sum3 += v
                Next
                Dim last As Integer = pos(pos.Count - 1)
                shares(last) += total - sum3
                If shares(last).Sign < 0 Then Throw Fail.Range("調整した値が負になります", AllocateErrorCodes.AdjustedNegative)
                Return shares
            End If
            Dim sumd As BigInteger = BigInteger.Zero
            For i As Integer = 0 To n - 1
                Dim v As BigInteger = Num.FloorDiv(total * w(i), s)
                shares.Add(v)
                sumd += v
            Next
            Dim remd As BigInteger = total - sumd
            If mode = 0 Then
                Dim order As New List(Of Integer)(pos)
                Dim rems As New Dictionary(Of Integer, BigInteger)()
                For Each i As Integer In order
                    rems(i) = Num.FloorMod(total * w(i), s)
                Next
                order.Sort(Function(x As Integer, y As Integer) CompareRem(rems, x, y))
                Dim k As Integer = 0
                While k < order.Count AndAlso k < remd
                    shares(order(k)) += 1
                    k += 1
                End While
            ElseIf mode = 1 Then
                shares(pos(0)) += remd
            Else
                shares(pos(pos.Count - 1)) += remd
            End If
            Return shares
        End Function

        Private Shared Function CompareRem(rems As Dictionary(Of Integer, BigInteger), x As Integer, y As Integer) As Integer
            Dim c As Integer = rems(y).CompareTo(rems(x))
            Return If(c <> 0, c, x.CompareTo(y))
        End Function

        Private Shared Function CompareRemArr(rems As BigInteger(), x As Integer, y As Integer) As Integer
            Dim c As Integer = rems(y).CompareTo(rems(x))
            Return If(c <> 0, c, x.CompareTo(y))
        End Function

        Private Shared Function ByRatioInner(total As Long, weights As IList(Of Long), mode As Integer) As List(Of Long)
            AllocCore.CheckEnum(mode, RemainderModes)
            If weights.Count = 0 OrElse AllocCore.AnyNegative(weights) OrElse AllocCore.Sum(weights).IsZero Then Throw Fail.Invalid(Nothing, "重みが不正です", AllocateErrorCodes.WeightsInvalid)
            AllocCore.AmountOk(total)
            If AllocCore.Sum(weights) >= AllocCore.AmountLimit Then Throw Fail.Range("重みの合計が範囲の外です", AllocateErrorCodes.SumOutOfRange)
            Dim sh As List(Of BigInteger) = SplitAbs(BigInteger.Abs(total), weights, mode)
            Dim res As New List(Of Long)()
            For Each x As BigInteger In sh
                res.Add(CLng(If(total < 0, BigInteger.Negate(x), x)))
            Next
            Return res
        End Function

        ''' <summary>total を重み（0 以上の整数の一覧）の比で配る。remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。重みが空・負・合計 0 は !INVALID、範囲の外は !RANGE</summary>
        Public Shared Function ByRatio(total As Long, weights As IList(Of Long), remainder As Integer) As List(Of Long)
            Try
                AllocCore.CheckEnum(remainder, RemainderModes)
                Num.CheckLongArg(total)
                AllocCore.CheckLongs(weights)
                AllocCore.NeedItems(weights)
                Return ByRatioInner(total, weights, remainder)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitByRatio, New Object() {total, weights, remainder})
                Throw
            End Try
        End Function

        ''' <summary>total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる</summary>
        Public Shared Function Equal(total As Long, n As Integer, remainder As Integer) As List(Of Long)
            Try
                AllocCore.CheckEnum(remainder, 4)
                Num.CheckLongArg(total)
                If n < 1 Then Throw Fail.Invalid(Nothing, "人数が 1 未満です", AllocateErrorCodes.PeopleLessThan1)
                AllocCore.AmountOk(total)
                If n > 1000 Then Throw Fail.Range("人数が多すぎます", AllocateErrorCodes.PeopleTooMany)
                Dim a As Long = If(total < 0, -total, total)
                Dim q As Long = a \ n
                Dim r As Long = a Mod n
                Dim outl As New List(Of Long)()
                For i As Integer = 0 To n - 1
                    outl.Add(q)
                Next
                If remainder = 0 Then
                    For i As Integer = 0 To CInt(r) - 1
                        outl(i) += 1
                    Next
                ElseIf remainder = 1 Then
                    For i As Integer = 0 To CInt(r) - 1
                        outl(n - 1 - i) += 1
                    Next
                ElseIf remainder = 2 Then
                    outl(0) += r
                Else
                    outl(n - 1) += r
                End If
                If total < 0 Then
                    For i As Integer = 0 To n - 1
                        outl(i) = -outl(i)
                    Next
                End If
                Return outl
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitEqual, New Object() {total, n, remainder})
                Throw
            End Try
        End Function

        ''' <summary>明細ごとの値引き額（行ごと）を返す（tsuhan が使う内部 API）。どの行も 0 以上・行の金額以下で、合計は discount に一致する。範囲の上限は見ない</summary>
        Public Shared Function DiscountShares(amounts As IList(Of Long), discount As Long, remainder As Integer) As List(Of Long)
            AllocCore.CheckEnum(remainder, RemainderModes)
            AllocCore.CheckLongs(amounts)
            Num.CheckLongArg(discount)
            If amounts.Count = 0 OrElse AllocCore.AnyNegative(amounts) OrElse discount < 0 OrElse discount > AllocCore.Sum(amounts) Then
                Throw Fail.Invalid(Nothing, "明細・値引きが不正です", AllocateErrorCodes.LinesDiscountInvalid)
            End If
            Return DiscountSharesInner(amounts, discount, remainder)
        End Function

        ''' <summary>明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す</summary>
        Public Shared Function Discount(amounts As IList(Of Long), discountAmount As Long, remainder As Integer) As List(Of Long)
            Try
                AllocCore.CheckEnum(remainder, RemainderModes)
                AllocCore.CheckLongs(amounts)
                Num.CheckLongArg(discountAmount)
                AllocCore.NeedItems(amounts)
                If amounts.Count = 0 OrElse AllocCore.AnyNegative(amounts) OrElse discountAmount < 0 OrElse discountAmount > AllocCore.Sum(amounts) Then
                    Throw Fail.Invalid(Nothing, "明細・値引きが不正です", AllocateErrorCodes.LinesDiscountInvalid)
                End If
                If discountAmount = 0 Then Return New List(Of Long)(amounts)
                AllocCore.AmountOk(discountAmount)
                If AllocCore.Sum(amounts) >= AllocCore.AmountLimit Then Throw Fail.Range("明細の合計が範囲の外です", AllocateErrorCodes.SumOutOfRange)
                Dim sh As List(Of Long) = DiscountSharesInner(amounts, discountAmount, remainder)
                Dim res As New List(Of Long)()
                For i As Integer = 0 To sh.Count - 1
                    res.Add(amounts(i) - sh(i))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitDiscount, New Object() {amounts, discountAmount, remainder})
                Throw
            End Try
        End Function

        ''' <summary>税抜の合計に 1 回だけ消費税を計算し、その税を明細の税抜金額の比で配る。行は [税抜, 消費税, 税込]（文字列）</summary>
        Public Shared Function TaxToLines(nets As IList(Of Long), rate As Integer, rounding As Integer, remainder As Integer) As List(Of String())
            Try
                AllocCore.CheckEnum(rounding, 4)
                AllocCore.CheckEnum(remainder, RemainderModes)
                AllocCore.CheckLongs(nets)
                AllocCore.NeedItems(nets)
                If nets.Count = 0 OrElse AllocCore.AnyNegative(nets) OrElse rate < 0 OrElse rate > 100 Then Throw Fail.Invalid(Nothing, "明細・税率が不正です", AllocateErrorCodes.LinesTaxInvalid)
                Dim total As BigInteger = AllocCore.Sum(nets)
                AllocCore.AmountOk(total)
                Dim taxAmt As Long = MileageTechno.HikariKit.Money.Tax.TaxOfNet(CLng(total), rate, CType(rounding, MileageTechno.HikariKit.Money.Rounding))
                Dim sh As List(Of Long)
                If total.Sign > 0 Then
                    sh = ByRatioInner(taxAmt, nets, remainder)
                Else
                    sh = New List(Of Long)()
                    For i As Integer = 0 To nets.Count - 1
                        sh.Add(0)
                    Next
                End If
                Dim res As New List(Of String())()
                For i As Integer = 0 To nets.Count - 1
                    res.Add(New String() {Num.Str(nets(i)), Num.Str(sh(i)), Num.Str(New BigInteger(nets(i)) + sh(i))})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitTaxToLines, New Object() {nets, rate, rounding, remainder})
                Throw
            End Try
        End Function

        Private Shared Function DiscountSharesInner(amounts As IList(Of Long), disc As Long, mode As Integer) As List(Of Long)
            Dim n As Integer = amounts.Count
            Dim total As BigInteger = AllocCore.Sum(amounts)
            Dim zero As New List(Of Long)()
            For i As Integer = 0 To n - 1
                zero.Add(0)
            Next
            If disc = 0 OrElse total.IsZero Then Return zero
            Dim sh As BigInteger() = New BigInteger(n - 1) {}
            Dim d As BigInteger = disc
            If mode = 3 Then
                Dim sum As BigInteger = BigInteger.Zero
                For i As Integer = 0 To n - 1
                    sh(i) = Num.RoundDiv(d * amounts(i), total, 1)
                    sum += sh(i)
                Next
                Dim carry As BigInteger = d - sum
                For i As Integer = n - 1 To 0 Step -1
                    Dim v As BigInteger = sh(i) + carry
                    Dim c As BigInteger = If(v < 0, BigInteger.Zero, v)
                    If c > amounts(i) Then c = amounts(i)
                    sh(i) = c
                    carry = v - c
                Next
            Else
                Dim sum As BigInteger = BigInteger.Zero
                For i As Integer = 0 To n - 1
                    sh(i) = Num.FloorDiv(d * amounts(i), total)
                    sum += sh(i)
                Next
                Dim remN As BigInteger = d - sum
                If mode = 0 Then
                    Dim order As New List(Of Integer)()
                    Dim rems As BigInteger() = New BigInteger(n - 1) {}
                    For i As Integer = 0 To n - 1
                        If amounts(i) > 0 Then order.Add(i)
                        rems(i) = Num.FloorMod(d * amounts(i), total)
                    Next
                    order.Sort(Function(x As Integer, y As Integer) CompareRemArr(rems, x, y))
                    Dim k As Integer = 0
                    While k < order.Count AndAlso k < remN
                        sh(order(k)) += 1
                        k += 1
                    End While
                Else
                    For k As Integer = 0 To n - 1
                        Dim i As Integer = If(mode = 1, k, n - 1 - k)
                        Dim take As BigInteger = BigInteger.Min(remN, amounts(i) - sh(i))
                        sh(i) += take
                        remN -= take
                    Next
                End If
            End If
            Dim res As New List(Of Long)()
            For i As Integer = 0 To n - 1
                res.Add(CLng(sh(i)))
            Next
            Return res
        End Function
    End Class

End Namespace
