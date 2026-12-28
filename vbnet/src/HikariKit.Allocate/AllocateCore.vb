Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Allocate

    ''' <summary>allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ</summary>
    Friend NotInheritable Class AllocCore

        Private Sub New()
        End Sub

        Public Shared ReadOnly AmountLimit As BigInteger = Num.Pow10(15)
        Public Shared ReadOnly FixedLimit As BigInteger = Num.Pow10(18)
        Public Const ListMax As Integer = 1000

        Public Shared Sub CheckEnum(v As Integer, n As Integer)
            If v < 0 OrElse v >= n Then Throw Fail.Invalid(Nothing, "番号が不正です", ComErrorCodes.BadEnum)
        End Sub

        Public Shared Sub CheckLongs(xs As IList(Of Long))
            For Each x As Long In xs
                Num.CheckLongArg(x)
            Next
        End Sub

        Public Shared Sub NeedItems(Of T)(xs As IList(Of T))
            If xs.Count > ListMax Then Throw Fail.Range("件数が多すぎます（" & ListMax.ToString(CultureInfo.InvariantCulture) & " 件まで）", BizcoreErrorCodes.TooManyItems)
        End Sub

        ''' <summary>小数の文字列 → 符号つきの整数と小数点以下の桁数。形の誤りは !INVALID、桁数の上限超過は !RANGE</summary>
        Public Shared Function ParseDec(s As String, <Out> ByRef frac As Integer, Optional maxDigits As Integer = 18, Optional maxFrac As Integer = 9) As BigInteger
            Dim v As BigInteger = Decimals.ParseParts(s, frac)
            Dim digits As Integer = s.Length - If(s(0) = "-"c, 1, 0) - If(s.IndexOf("."c) >= 0, 1, 0)
            If frac > maxFrac OrElse digits > maxDigits Then Throw Fail.Range("桁数が多すぎます", BizcoreErrorCodes.DecimalTooLong)
            Return v
        End Function

        Public Shared Function ParseDecList(items As IList(Of String), <Out> ByRef fracs As Integer(), maxDigits As Integer, maxFrac As Integer) As BigInteger()
            NeedItems(items)
            Dim vs As BigInteger() = New BigInteger(items.Count - 1) {}
            Dim fr As Integer() = New Integer(items.Count - 1) {}
            For i As Integer = 0 To items.Count - 1
                vs(i) = ParseDec(items(i), fr(i), maxDigits, maxFrac)
            Next
            fracs = fr
            Return vs
        End Function

        Public Shared Function AmountOk(a As BigInteger) As BigInteger
            If BigInteger.Abs(a) >= AmountLimit Then Throw Fail.Range("金額が範囲の外です", AllocateErrorCodes.AmountOutOfRange)
            Return a
        End Function

        Public Shared Function FmtDecChecked(u As BigInteger, scale As Integer) As String
            If BigInteger.Abs(u) >= FixedLimit Then Throw Fail.Range("結果が範囲の外です", AllocateErrorCodes.ResultOutOfRange)
            Return Decimals.Format(u, scale)
        End Function

        Public Shared Function Sum(xs As IList(Of Long)) As BigInteger
            Dim s As BigInteger = BigInteger.Zero
            For Each x As Long In xs
                s += x
            Next
            Return s
        End Function

        Public Shared Function AnyNegative(xs As IList(Of Long)) As Boolean
            For Each x As Long In xs
                If x < 0 Then Return True
            Next
            Return False
        End Function
    End Class

End Namespace
