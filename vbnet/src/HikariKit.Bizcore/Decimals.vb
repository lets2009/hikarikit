Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Globalization
Imports System.Numerics
Imports System.Runtime.InteropServices
Imports System.Text

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>小数の文字列（<c>12.345</c>・<c>-0.5</c>）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）</summary>
    Public NotInheritable Class Decimals

        Private Sub New()
        End Sub

        Private Structure Parts
            Public Neg As Boolean
            Public Ip As String
            Public Fp As String
        End Structure

        ''' <summary>書き方 <c>-?[0-9]+(\.[0-9]+)?</c>（ASCII の数字だけ）</summary>
        Private Shared Function Match(s As String, <Out> ByRef p As Parts) As Boolean
            p = New Parts()
            If s Is Nothing Then Return False
            Dim i As Integer = 0
            If s.Length > 0 AndAlso s(0) = "-"c Then
                p.Neg = True
                i = 1
            End If
            Dim st As Integer = i
            While i < s.Length AndAlso s(i) >= "0"c AndAlso s(i) <= "9"c
                i += 1
            End While
            If i = st Then Return False
            p.Ip = s.Substring(st, i - st)
            p.Fp = ""
            If i = s.Length Then Return True
            If s(i) <> "."c Then Return False
            i += 1
            Dim fs As Integer = i
            While i < s.Length AndAlso s(i) >= "0"c AndAlso s(i) <= "9"c
                i += 1
            End While
            If i = fs OrElse i <> s.Length Then Return False
            p.Fp = s.Substring(fs)
            Return True
        End Function

        ''' <summary>小数の文字列を 符号・整数部・小数部（ASCII の数字だけ）に分ける。書き方（<c>-?[0-9]+(\.[0-9]+)?</c>）に合わなければ false</summary>
        Public Shared Function Split(s As String, <Out> ByRef neg As Boolean, <Out> ByRef ip As String, <Out> ByRef fp As String) As Boolean
            Dim p As New Parts()
            Dim ok As Boolean = Match(s, p)
            neg = p.Neg
            ip = p.Ip
            fp = p.Fp
            Return ok
        End Function

        ''' <summary>小数の文字列 → (符号つきの整数, 小数点以下の桁数)。<c>-1.50</c> → (-150, 2)。形の誤りは !INVALID@where</summary>
        Public Shared Function ParseParts(s As String, <Out> ByRef scale As Integer, Optional [where] As String = Nothing) As BigInteger
            Dim p As New Parts()
            If Not Match(s, p) Then Throw Fail.Invalid([where], "小数ではありません", BizcoreErrorCodes.NotDecimal)
            Dim v As BigInteger = BigInteger.Parse(p.Ip & p.Fp, CultureInfo.InvariantCulture)
            scale = p.Fp.Length
            Return If(p.Neg, BigInteger.Negate(v), v)
        End Function

        ''' <summary>
        ''' 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
        ''' 整数部（先頭の 0 を除く）が maxIntDigits 桁を超えるときは !INVALID@where
        ''' </summary>
        Public Shared Function Parse(s As String, scale As Integer, Optional allowNeg As Boolean = False, Optional [where] As String = Nothing, Optional maxIntDigits As Integer? = Nothing) As BigInteger
            Dim p As New Parts()
            If Not Match(s, p) OrElse (p.Neg AndAlso Not allowNeg) Then Throw Fail.Invalid([where], "小数ではありません", BizcoreErrorCodes.NotDecimal)
            If p.Fp.Length > scale Then Throw Fail.Invalid([where], "小数点以下の桁が多すぎます", BizcoreErrorCodes.TooManyDecimals)
            If maxIntDigits.HasValue AndAlso p.Ip.TrimStart("0"c).Length > maxIntDigits.Value Then Throw Fail.Invalid([where], "桁が多すぎます", BizcoreErrorCodes.TooManyIntDigits)
            Dim digits As String = p.Ip & p.Fp.PadRight(scale, "0"c)
            Dim v As BigInteger = BigInteger.Parse(digits, CultureInfo.InvariantCulture)
            Return If(p.Neg, BigInteger.Negate(v), v)
        End Function

        ''' <summary>
        ''' 10^scale 倍の整数 v を小数の文字列にする（<c>Format(-150, 2)</c> → <c>-1.50</c>）。
        ''' trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない
        ''' </summary>
        Public Shared Function Format(v As BigInteger, scale As Integer, Optional trim As Boolean = False) As String
            Dim neg As Boolean = v.Sign < 0
            Dim a As BigInteger = If(neg, BigInteger.Negate(v), v)
            Dim s As String
            If scale <= 0 Then
                s = a.ToString(CultureInfo.InvariantCulture)
            Else
                Dim fp As BigInteger
                Dim ip As BigInteger = BigInteger.DivRem(a, Num.Pow10(scale), fp)
                Dim f As String = fp.ToString(CultureInfo.InvariantCulture).PadLeft(scale, "0"c)
                If trim Then f = f.TrimEnd("0"c)
                s = ip.ToString(CultureInfo.InvariantCulture) & If(f.Length > 0, "." & f, "")
            End If
            Return If(neg AndAlso Not a.IsZero, "-" & s, s)
        End Function
    End Class

End Namespace
