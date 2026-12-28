Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Globalization
Imports System.Numerics

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>
    ''' 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv。
    ''' 端数処理の番号（どのモジュールも同じ）: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
    ''' 負の数は 0 を中心に対称（絶対値で処理して符号を戻す）。
    ''' </summary>
    Public NotInheritable Class Num

        Private Sub New()
        End Sub

        ''' <summary>2^63−1</summary>
        Public Shared ReadOnly I64 As BigInteger = New BigInteger(Long.MaxValue)

        ''' <summary>10^n</summary>
        Public Shared Function Pow10(n As Integer) As BigInteger
            Return BigInteger.Pow(New BigInteger(10), n)
        End Function

        ''' <summary>端数処理: 切り捨て（0）</summary>
        Public Const RoundDown As Integer = 0
        ''' <summary>端数処理: 四捨五入（1）</summary>
        Public Const HalfUp As Integer = 1
        ''' <summary>端数処理: 切り上げ（2）</summary>
        Public Const RoundUp As Integer = 2
        ''' <summary>端数処理: 銀行型（3）</summary>
        Public Const HalfEven As Integer = 3
        ''' <summary>端数処理: 五捨六入（4）</summary>
        Public Const HalfDown As Integer = 4

        ''' <summary>空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない）</summary>
        Public Shared Function IsAsciiDigits(s As String) As Boolean
            If s Is Nothing OrElse s.Length = 0 Then Return False
            For i As Integer = 0 To s.Length - 1
                If s(i) < "0"c OrElse s(i) > "9"c Then Return False
            Next
            Return True
        End Function

        ''' <summary>|x| が 2^63−1 を超えたら !RANGE（64 ビットの最小値も使わない）。x を返す</summary>
        Public Shared Function CheckI64(x As BigInteger) As Long
            If x > Long.MaxValue OrElse x < -Long.MaxValue Then Throw Fail.Range("64 ビットの整数に入りません", BizcoreErrorCodes.Int64Overflow)
            Return CLng(x)
        End Function

        ''' <summary>long の引数の −2^63 はどの関数でも受けない（!INVALID）</summary>
        Public Shared Function CheckLongArg(x As Long) As Long
            If x = Long.MinValue Then Throw Fail.Invalid(Nothing, "64 ビットの最小値は受けません", ComErrorCodes.Int64Min)
            Return x
        End Function

        ''' <summary>端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID</summary>
        Public Shared Function CheckRoundMode(mode As Long, Optional allowHalfDown As Boolean = False) As Integer
            If mode < 0 OrElse mode > If(allowHalfDown, 4, 3) Then Throw Fail.Invalid(Nothing, "端数処理の番号が不正です", ComErrorCodes.BadEnum)
            Return CInt(mode)
        End Function

        ''' <summary>BigInteger の絶対値</summary>
        Private Shared Function Abs(v As BigInteger) As BigInteger
            Return If(v.Sign < 0, BigInteger.Negate(v), v)
        End Function

        ''' <summary>BigInteger の床の商（割る数は正）</summary>
        Public Shared Function FloorDiv(a As BigInteger, b As BigInteger) As BigInteger
            Dim r As BigInteger
            Dim q As BigInteger = BigInteger.DivRem(a, b, r)
            If r.Sign <> 0 AndAlso ((r.Sign < 0) <> (b.Sign < 0)) Then q -= BigInteger.One
            Return q
        End Function

        ''' <summary>BigInteger の床の余り（割る数は正。結果は 0 以上）</summary>
        Public Shared Function FloorMod(a As BigInteger, b As BigInteger) As BigInteger
            Dim r As BigInteger = BigInteger.Remainder(a, b)
            If r.Sign <> 0 AndAlso ((r.Sign < 0) <> (b.Sign < 0)) Then r += b
            Return r
        End Function

        ''' <summary>n ÷ d（d &gt; 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）</summary>
        Public Shared Function RoundDiv(n As BigInteger, d As BigInteger, mode As Integer) As BigInteger
            If d.Sign <= 0 Then Throw Fail.Invalid(Nothing, "割る数が 0 以下です", BizcoreErrorCodes.BadDivisor)
            If mode < 0 OrElse mode > 4 Then Throw Fail.Invalid(Nothing, "端数処理の番号が不正です", ComErrorCodes.BadEnum)
            Dim a As BigInteger = Abs(n)
            Dim r As BigInteger
            Dim q As BigInteger = BigInteger.DivRem(a, d, r)
            Dim up As Boolean
            If r.IsZero OrElse mode = RoundDown Then
                up = False
            ElseIf mode = RoundUp Then
                up = True
            Else
                Dim twice As BigInteger = r * 2
                Dim c As Integer = twice.CompareTo(d)
                If c <> 0 Then
                    up = c > 0
                ElseIf mode = HalfUp Then
                    up = True
                ElseIf mode = HalfEven Then
                    up = Not q.IsEven
                Else
                    up = False
                End If
            End If
            Dim v As BigInteger = If(up, q + BigInteger.One, q)
            Return If(n.Sign < 0, BigInteger.Negate(v), v)
        End Function

        ''' <summary>n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない）</summary>
        Public Shared Function Isqrt(n As BigInteger) As BigInteger
            If n.Sign < 0 Then Throw Fail.Invalid(Nothing, "負の数の平方根です", BizcoreErrorCodes.NegativeSqrt)
            If n.IsZero Then Return BigInteger.Zero
            Dim bits As Integer = 0
            Dim t As BigInteger = n
            While Not t.IsZero
                bits += 1
                t >>= 1
            End While
            Dim x As BigInteger = BigInteger.One << ((bits + 1) \ 2)
            While True
                Dim y As BigInteger = (x + n / x) >> 1
                If y >= x Then Return x
                x = y
            End While
            Return x
        End Function

        ''' <summary>
        ''' 文字列の中の整数（spec・表の欄など）。形は <c>-?[0-9]+</c>（ASCII だけ。<c>+</c>・空白・全角は不可）で 18 桁まで。
        ''' 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（rangeIsError なら !RANGE）。
        ''' </summary>
        Public Shared Function ParseAsciiInt(s As String, Optional lo As Long? = Nothing, Optional hi As Long? = Nothing, Optional [where] As String = Nothing, Optional rangeIsError As Boolean = False) As Long
            If s Is Nothing Then Throw Fail.Invalid([where], "整数ではありません", BizcoreErrorCodes.NotInteger)
            Dim st As Integer = If(s.Length > 0 AndAlso s(0) = "-"c, 1, 0)
            If s.Length - st < 1 OrElse s.Length - st > 18 OrElse Not IsAsciiDigits(s.Substring(st)) Then
                Throw Fail.Invalid([where], "整数ではありません", BizcoreErrorCodes.NotInteger)
            End If
            Dim v As Long = Long.Parse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture)
            If lo.HasValue AndAlso v < lo.Value Then Throw Fail.Invalid([where], "範囲の外です", BizcoreErrorCodes.IntegerNotAllowed)
            If hi.HasValue AndAlso v > hi.Value Then
                If rangeIsError Then Throw Fail.Range("範囲の外です", BizcoreErrorCodes.IntegerTooLarge)
                Throw Fail.Invalid([where], "範囲の外です", BizcoreErrorCodes.IntegerNotAllowed)
            End If
            Return v
        End Function

        ''' <summary>整数を文字にする（地域設定に左右されない）</summary>
        Public Shared Function Str(v As Long) As String
            Return v.ToString(CultureInfo.InvariantCulture)
        End Function

        ''' <summary>整数を文字にする（地域設定に左右されない）</summary>
        Public Shared Function Str(v As BigInteger) As String
            Return v.ToString(CultureInfo.InvariantCulture)
        End Function
    End Class

End Namespace
