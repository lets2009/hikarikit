Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Runtime.InteropServices

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>整数 ＋ 小数点以下の桁数で持つ小数</summary>
    Public Structure Dec
        ''' <summary>10^Sc 倍の整数</summary>
        Public M As BigInteger
        ''' <summary>小数点以下の桁数</summary>
        Public Sc As Integer

        ''' <summary>作る</summary>
        Public Sub New(m As BigInteger, sc As Integer)
            Me.M = m
            Me.Sc = sc
        End Sub
    End Structure

    ''' <summary>
    ''' 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
    ''' 小数は「整数 ＋ 小数点以下の桁数」で持つ。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
    ''' 途中の計算は 64 ビットを超えてよい。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
    ''' </summary>
    Public NotInheritable Class Scaled

        Private Sub New()
        End Sub

        ''' <summary>2^63−1</summary>
        Public Shared ReadOnly I64 As BigInteger = Num.I64
        ''' <summary>一覧の長さ・表の行数の上限</summary>
        Public Const NMax As Integer = 100000
        ''' <summary>小数 1 つの数字の個数の上限</summary>
        Public Const DigTotal As Integer = 15
        ''' <summary>小数点以下の桁数の上限</summary>
        Public Const DigFrac As Integer = 9
        ''' <summary>共通の桁数にそろえた値の絶対値の上限（これ未満）</summary>
        Public Shared ReadOnly ScaledMax As BigInteger = BigInteger.Pow(New BigInteger(10), 15)

        ''' <summary>答えの確かめ。|x| が 2^63−1 を超えたら !RANGE</summary>
        Public Shared Function Ck(x As BigInteger) As BigInteger
            Return Num.CheckI64(x)
        End Function

        ''' <summary>小数の文字列 → (整数, 桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE</summary>
        Public Shared Function ParseDec(s As String) As Dec
            Dim neg As Boolean
            Dim ip As String = Nothing
            Dim fp As String = Nothing
            If Not Decimals.Split(s, neg, ip, fp) Then Throw Fail.Invalid(Nothing, "小数ではありません", BizcoreErrorCodes.NotDecimal)
            If ip.Length + fp.Length > DigTotal OrElse fp.Length > DigFrac Then Throw Fail.Range("小数の桁が多すぎます", BizcoreErrorCodes.DecimalTooLong)
            Dim v As BigInteger = BigInteger.Parse(ip & fp, CultureInfo.InvariantCulture)
            Return New Dec(If(neg, -v, v), fp.Length)
        End Function

        ''' <summary>spec の小数。形・桁数の誤りは !INVALID@名前</summary>
        Public Shared Function SDec(spec As Spec, name As String) As Dec
            Try
                Return ParseDec(spec.Str(name))
            Catch generatedException As HikariKitException
                Throw Fail.Invalid(name, "小数の指定が不正です", BizcoreErrorCodes.BadDecimalSpec)
            End Try
        End Function

        ''' <summary>桁数 sc の整数 m を桁数 S（S &gt;= sc）にそろえる。絶対値が 10^15 以上なら !RANGE</summary>
        Public Shared Function Rescale(m As BigInteger, sc As Integer, S As Integer) As BigInteger
            Dim x As BigInteger = m * Num.Pow10(S - sc)
            If BigInteger.Abs(x) >= ScaledMax Then Throw Fail.Range("値が大きすぎます", BizcoreErrorCodes.ValueTooLarge)
            Return x
        End Function

        ''' <summary>小数の文字列の一覧 → 共通の桁数にそろえた整数のリスト。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE</summary>
        Public Shared Function ParseDlist(items As IList(Of String), <Out> ByRef S As Integer, Optional nmax As Integer = NMax) As List(Of BigInteger)
            Dim res As New List(Of BigInteger)()
            S = 0
            If items Is Nothing OrElse items.Count = 0 Then Return res
            Dim ps As New List(Of Dec)()
            For Each p As String In items
                ps.Add(ParseDec(p))
            Next
            If ps.Count > nmax Then Throw Fail.Range("件数が多すぎます", BizcoreErrorCodes.TooManyItems)
            For Each d As Dec In ps
                If d.Sc > S Then S = d.Sc
            Next
            For Each d As Dec In ps
                res.Add(Rescale(d.M, d.Sc, S))
            Next
            Return res
        End Function

        ''' <summary>桁数 S の整数のリストを桁数 S2（&gt;= S）にそろえる</summary>
        Public Shared Function Realign(xs As IList(Of BigInteger), S As Integer, S2 As Integer) As List(Of BigInteger)
            Dim res As New List(Of BigInteger)()
            For Each x As BigInteger In xs
                res.Add(Rescale(x, S, S2))
            Next
            Return res
        End Function

        ''' <summary>文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）</summary>
        Public Shared Sub NeedList(count As Integer, Optional nmax As Integer = NMax)
            If count > nmax Then Throw Fail.Range("件数が多すぎます", BizcoreErrorCodes.TooManyItems)
        End Sub

        ''' <summary>表の行数を確かめる（nmax を超えたら !RANGE）</summary>
        Public Shared Sub NeedRows(count As Integer, Optional nmax As Integer = NMax)
            If count > nmax Then Throw Fail.Range("行が多すぎます", BizcoreErrorCodes.TooManyRows)
        End Sub

        ''' <summary>(整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）</summary>
        Public Shared Function FmtDec(m As BigInteger, sc As Integer) As String
            Dim neg As Boolean = m.Sign < 0
            Dim a As BigInteger = BigInteger.Abs(m)
            Dim body As String = a.ToString(CultureInfo.InvariantCulture)
            If sc > 0 Then
                body = body.PadLeft(sc + 1, "0"c)
                body = body.Substring(0, body.Length - sc) & "." & body.Substring(body.Length - sc)
            End If
            Return If(neg AndAlso Not a.IsZero, "-" & body, body)
        End Function

        ''' <summary>答えの書き出し。|m| が 2^63−1 を超えたら !RANGE</summary>
        Public Shared Function FmtAns(m As BigInteger, sc As Integer) As String
            Return FmtDec(Ck(m), sc)
        End Function

        ''' <summary>端数処理の番号 0〜3（外は !INVALID）</summary>
        Public Shared Function PMode(mode As Long) As Integer
            Return Num.CheckRoundMode(mode)
        End Function

        ''' <summary>小数点以下の桁数 0〜9（外は !INVALID）</summary>
        Public Shared Function PDigits(d As Long) As Integer
            If d < 0 OrElse d > DigFrac Then Throw Fail.Invalid(Nothing, "桁数が 0〜9 ではありません", BizcoreErrorCodes.BadDigits)
            Return CInt(d)
        End Function

        ''' <summary>num ÷ den × 10^e（den &gt; 0。e は負でもよい）を端数処理した整数（答えの確かめなし）</summary>
        Public Shared Function DivRoundNock(num As BigInteger, den As BigInteger, e As Integer, mode As Integer) As BigInteger
            If e >= 0 Then Return Bizcore.Num.RoundDiv(num * Bizcore.Num.Pow10(e), den, mode)
            Return Bizcore.Num.RoundDiv(num, den * Bizcore.Num.Pow10(-e), mode)
        End Function

        ''' <summary>num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE</summary>
        Public Shared Function DivRound(num As BigInteger, den As BigInteger, e As Integer, mode As Integer) As BigInteger
            Return Ck(DivRoundNock(num, den, e, mode))
        End Function

        ''' <summary>値 num ÷ (den × 10^sFrom)（den &gt; 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する</summary>
        Public Shared Function ScaledDiv(num As BigInteger, den As BigInteger, sFrom As Integer, d As Integer, mode As Integer) As BigInteger
            Return DivRound(num, den, d - sFrom, mode)
        End Function

        ''' <summary>sqrt(W/D) × 10^e（W &gt;= 0, D &gt; 0, e &gt;= 0）を端数処理した整数。整数の平方根で正確に</summary>
        Public Shared Function SqrtRatioRound(W As BigInteger, D As BigInteger, e As Integer, mode As Integer) As BigInteger
            Dim X As BigInteger = W * Num.Pow10(2 * e)
            Dim r As BigInteger = Num.Isqrt(X / D)
            If mode = 0 Then Return Ck(r)
            Dim exact As Boolean = (r * r * D = X)
            If mode = 2 Then Return Ck(r + If(exact, BigInteger.Zero, BigInteger.One))
            Dim lhs As BigInteger = 4 * X
            Dim t As BigInteger = 2 * r + 1
            Dim rhs As BigInteger = D * t * t
            Dim up As Boolean
            If mode = 1 Then
                up = lhs >= rhs
            Else
                up = lhs > rhs OrElse (lhs = rhs AndAlso Not r.IsEven)
            End If
            Return Ck(r + If(up, BigInteger.One, BigInteger.Zero))
        End Function

        ''' <summary>10^k（k は 0〜18。外は !RANGE）</summary>
        Public Shared Function Pow10(k As Integer) As BigInteger
            If k < 0 OrElse k > 18 Then Throw Fail.Range("桁が大きすぎます", BizcoreErrorCodes.ValueTooLarge)
            Return Num.Pow10(k)
        End Function
    End Class

End Namespace
