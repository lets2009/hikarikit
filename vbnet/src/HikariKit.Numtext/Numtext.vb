Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Runtime.InteropServices
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Numtext

    ''' <summary>numtext の共通の部品（内部）</summary>
    Friend NotInheritable Class NumCore

        Private Sub New()
        End Sub

        Public Shared ReadOnly AmountLimit As BigInteger = Num.Pow10(15)
        Public Shared ReadOnly FixedLimit As BigInteger = Num.Pow10(18)
        Public Const TextMax As Integer = 100
        Public Const RunIntMax As Integer = 18
        Public Const RunFracAmount As Integer = 6
        Public Const RunFracFixed As Integer = 18
        Private Const NegMarks As String = "-▲△"
        Private Const Signs As String = "-+▲△"

        Public Shared Sub CheckMode(mode As Integer)
            If mode < 0 OrElse mode > 3 Then Throw Fail.Invalid(Nothing, "端数処理の番号が不正です", ComErrorCodes.BadEnum)
        End Sub

        Public Shared Sub CheckEnum(v As Integer, n As Integer)
            If v < 0 OrElse v >= n Then Throw Fail.Invalid(Nothing, "番号が不正です", ComErrorCodes.BadEnum)
        End Sub

        Private Shared Function ToHalf(s As String) As String
            Return Tables.FullwidthAsciiToHalf(s).Replace("−", "-").Replace("￥", "¥")
        End Function

        Private Shared ReadOnly SpaceChars As Char() = New Char() {" "c, "　"c}

        ''' <summary>符号・かっこ・通貨記号・円 を取り除いて本体と負かを返す</summary>
        Public Shared Function StripWrappers(text As String, <Out> ByRef neg As Boolean) As String
            If CodePoints.Length(text) > TextMax Then Throw Fail.Parse("文字列が長すぎます", Nothing, NumtextErrorCodes.TextTooLong)
            Dim t As String = ToHalf(text).Trim(SpaceChars)
            Dim signList As New List(Of Char)()
            If t.Length >= 2 AndAlso t(0) = "("c AndAlso t(t.Length - 1) = ")"c Then
                signList.Add("("c)
                t = t.Substring(1, t.Length - 2).Trim(SpaceChars)
            End If
            If t.Length > 0 AndAlso Signs.IndexOf(t(0)) >= 0 Then
                signList.Add(t(0))
                t = t.Substring(1).TrimStart(SpaceChars)
            End If
            Dim cur As Boolean = False
            If t.Length > 0 AndAlso t(0) = "¥"c Then
                cur = True
                t = t.Substring(1).TrimStart(SpaceChars)
            End If
            If t.Length > 0 AndAlso Signs.IndexOf(t(0)) >= 0 Then
                signList.Add(t(0))
                t = t.Substring(1).TrimStart(SpaceChars)
            End If
            If t.Length > 0 AndAlso t(t.Length - 1) = "円"c Then
                If cur Then Throw Fail.Parse("¥ と 円 が両方あります", Nothing, NumtextErrorCodes.CurrencyMarkConflict)
                t = t.Substring(0, t.Length - 1).TrimEnd(SpaceChars)
            End If
            If signList.Count > 1 Then Throw Fail.Parse("符号が 2 つあります", Nothing, NumtextErrorCodes.TooManySigns)
            neg = signList.Count > 0 AndAlso (signList(0) = "("c OrElse NegMarks.IndexOf(signList(0)) >= 0)
            Return t
        End Function

        Private Shared Function IsDigit(c As Char) As Boolean
            Return AscW(c) >= AscW("0"c) AndAlso AscW(c) <= AscW("9"c)
        End Function

        ''' <summary>数字の並び（3 桁区切り・小数点あり）を pos から読む。読めたら終わりの位置、読めなければ -1</summary>
        Public Shared Function MatchNum(s As String, pos As Integer) As Integer
            Dim i As Integer = pos
            While i < s.Length AndAlso IsDigit(s(i))
                i += 1
            End While
            Dim run As Integer = i - pos
            If run = 0 Then Return -1
            Dim endPos As Integer = i
            If run <= 3 Then
                Dim j As Integer = i
                Dim any As Boolean = False
                While j + 3 < s.Length AndAlso s(j) = ","c AndAlso IsDigit(s(j + 1)) AndAlso IsDigit(s(j + 2)) AndAlso IsDigit(s(j + 3))
                    j += 4
                    any = True
                End While
                If any Then endPos = j
            End If
            If endPos < s.Length AndAlso s(endPos) = "."c Then
                Dim k As Integer = endPos + 1
                While k < s.Length AndAlso IsDigit(s(k))
                    k += 1
                End While
                If k > endPos + 1 Then endPos = k
            End If
            Return endPos
        End Function

        ''' <summary>数字の並びの値（整数部と小数部をつなげた整数）と小数部の桁数。桁数の上限超過は flag に記録</summary>
        Public Shared Function NumValue(text As String, fracMax As Integer, ByRef flag As Boolean, <Out> ByRef f As Integer) As BigInteger
            Dim s As String = text.Replace(",", "")
            Dim dot As Integer = s.IndexOf("."c)
            Dim ip As String = If(dot < 0, s, s.Substring(0, dot))
            Dim fp As String = If(dot < 0, "", s.Substring(dot + 1))
            If ip.Length > RunIntMax OrElse fp.Length > fracMax Then
                flag = True
                f = 0
                Return BigInteger.Zero
            End If
            f = fp.Length
            Return BigInteger.Parse(ip & fp, CultureInfo.InvariantCulture)
        End Function

        Public Shared Function Comma(v As BigInteger) As String
            ' 呼ぶ側が 0 以上だけを渡す（符号は呼ぶ側で付ける）
            Dim s As String = v.ToString(CultureInfo.InvariantCulture)
            Dim sb As New StringBuilder()
            For i As Integer = 0 To s.Length - 1
                If i > 0 AndAlso (s.Length - i) Mod 3 = 0 Then sb.Append(","c)
                sb.Append(s(i))
            Next
            Return sb.ToString()
        End Function
    End Class

    ''' <summary>数字のゆれを読む（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）</summary>
    Public NotInheritable Class Parse

        Private Sub New()
        End Sub

        ''' <summary>数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。読めなければ !PARSE、scale が 0〜9 の外は !INVALID、10^18 以上・桁数超過は !RANGE</summary>
        Public Shared Function [Fixed](text As String, scale As Integer, rounding As Integer) As Long
            Try
                NumCore.CheckMode(rounding)
                If scale < 0 OrElse scale > 9 Then Throw Fail.Invalid(Nothing, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits)
                Dim neg As Boolean
                Dim body As String = NumCore.StripWrappers(text, neg)
                Dim endPos As Integer = NumCore.MatchNum(body, 0)
                If endPos <> body.Length Then Throw Fail.Parse("数字として読めません", Nothing, NumtextErrorCodes.NotANumber)
                Dim flag As Boolean = False
                Dim f As Integer
                Dim u As BigInteger = NumCore.NumValue(body, NumCore.RunFracFixed, flag, f)
                If flag Then Throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits)
                Dim v As BigInteger = Num.RoundDiv(u * Num.Pow10(scale), Num.Pow10(f), rounding)
                If v >= NumCore.FixedLimit Then Throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Return CLng(If(neg, BigInteger.Negate(v), v))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookParseFixed, New Object() {text, scale, rounding})
                Throw
            End Try
        End Function

        Private Shared Function SmallOrder(c As Char) As Integer
            Select Case c
                Case "千"c
                    Return 3
                Case "百"c
                    Return 2
                Case "十"c
                    Return 1
            End Select
            Return -1
        End Function

        Private Shared Function BigOrder(c As Char) As Integer
            Select Case c
                Case "兆"c
                    Return 3
                Case "億"c
                    Return 2
                Case "万"c
                    Return 1
            End Select
            Return -1
        End Function

        ''' <summary>数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。読めなければ !PARSE。10^15 以上・桁数超過は !RANGE</summary>
        Public Shared Function Amount(text As String, rounding As Integer) As Long
            Try
                NumCore.CheckMode(rounding)
                Dim neg As Boolean
                Dim body As String = NumCore.StripWrappers(text, neg)
                If body.Length = 0 Then Throw Fail.Parse("数字がありません", Nothing, NumtextErrorCodes.NotANumber)
                Dim flag As Boolean = False
                Dim k As BigInteger = Num.Pow10(NumCore.RunFracAmount)
                Dim pos As Integer = 0
                Dim n As Integer = body.Length
                Dim lastBig As Integer = 4
                Dim total As BigInteger = BigInteger.Zero
                While True
                    Dim sec As BigInteger = BigInteger.Zero
                    Dim lastSmall As Integer = 4
                    Dim anyTerm As Boolean = False
                    While True
                        Dim hasNum As Boolean = False
                        Dim nv As BigInteger = BigInteger.Zero
                        Dim e As Integer = NumCore.MatchNum(body, pos)
                        If e >= 0 Then
                            Dim f As Integer
                            Dim u As BigInteger = NumCore.NumValue(body.Substring(pos, e - pos), NumCore.RunFracAmount, flag, f)
                            nv = u * Num.Pow10(NumCore.RunFracAmount - f)
                            hasNum = True
                            pos = e
                        End If
                        Dim o As Integer = If(pos < n, SmallOrder(body(pos)), -1)
                        If o >= 0 Then
                            If o >= lastSmall Then Throw Fail.Parse("単位の順序が不正です", Nothing, NumtextErrorCodes.BadUnitOrder)
                            sec += If(hasNum, nv, k) * Num.Pow10(o)
                            lastSmall = o
                            pos += 1
                            anyTerm = True
                            Continue While
                        End If
                        If hasNum Then
                            sec += nv
                            anyTerm = True
                        End If
                        Exit While
                    End While
                    If Not anyTerm Then Throw Fail.Parse("数字がありません", Nothing, NumtextErrorCodes.NotANumber)
                    Dim bo As Integer = If(pos < n, BigOrder(body(pos)), -1)
                    If bo >= 0 Then
                        If bo >= lastBig Then Throw Fail.Parse("単位の順序が不正です", Nothing, NumtextErrorCodes.BadUnitOrder)
                        total += sec * Num.Pow10(4 * bo)
                        lastBig = bo
                        pos += 1
                        If pos = n Then Exit While
                        Continue While
                    End If
                    total += sec
                    If pos <> n Then Throw Fail.Parse("読めない文字があります", Nothing, NumtextErrorCodes.NotANumber)
                    Exit While
                End While
                If flag Then Throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits)
                Dim v As BigInteger = Num.RoundDiv(total, k, rounding)
                If v >= NumCore.AmountLimit Then Throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Return CLng(If(neg, BigInteger.Negate(v), v))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookParseAmount, New Object() {text, rounding})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>漢数字・大字</summary>
    Public NotInheritable Class Kanji

        Private Sub New()
        End Sub

        Private Const KanjiMax As Integer = 60
        Private Const Digits As String = "〇一二三四五六七八九"

        Private Shared Function Digit(c As Char) As Integer
            Dim i As Integer = Digits.IndexOf(c)
            If i >= 0 Then Return i
            Select Case c
                Case "壱"c
                    Return 1
                Case "弐"c
                    Return 2
                Case "参"c
                    Return 3
            End Select
            Return -1
        End Function

        Private Shared Function SmallOrder(c As Char) As Integer
            Select Case c
                Case "十"c, "拾"c
                    Return 1
                Case "百"c
                    Return 2
                Case "千"c
                    Return 3
            End Select
            Return -1
        End Function

        Private Shared Function BigOrder(c As Char) As Integer
            Select Case c
                Case "万"c
                    Return 1
                Case "億"c
                    Return 2
                Case "兆"c
                    Return 3
            End Select
            Return -1
        End Function

        ''' <summary>漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。読めなければ !PARSE（60 文字まで）。位取りの書き方は 16 桁を超えると !RANGE</summary>
        Public Shared Function Parse(text As String) As Long
            Try
                If CodePoints.Length(text) > KanjiMax Then Throw Fail.Parse("文字列が長すぎます", Nothing, NumtextErrorCodes.TextTooLong)
                Dim t As String = text
                If t.StartsWith("金", StringComparison.Ordinal) Then t = t.Substring(1)
                If t.EndsWith("円也", StringComparison.Ordinal) Then
                    t = t.Substring(0, t.Length - 2)
                ElseIf t.EndsWith("円", StringComparison.Ordinal) Then
                    t = t.Substring(0, t.Length - 1)
                End If
                If t.Length = 0 Then Throw Fail.Parse("数字がありません", Nothing, NumtextErrorCodes.NotANumber)
                If t = "零" Then Return 0
                Dim allDigits As Boolean = True
                For Each c As Char In t
                    If Digit(c) < 0 Then allDigits = False
                Next
                If allDigits Then
                    If t.Length > 16 Then Throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits)
                    Dim v As Long = 0
                    For Each c As Char In t
                        v = v * 10 + Digit(c)
                    Next
                    Return v
                End If
                Dim pos As Integer = 0
                Dim n As Integer = t.Length
                Dim lastBig As Integer = 4
                Dim total As BigInteger = BigInteger.Zero
                While True
                    Dim sec As BigInteger = BigInteger.Zero
                    Dim lastSmall As Integer = 4
                    Dim anyTerm As Boolean = False
                    While True
                        Dim d As Integer = -1
                        If pos < n AndAlso Digit(t(pos)) >= 0 AndAlso t(pos) <> "〇"c Then
                            d = Digit(t(pos))
                            pos += 1
                        End If
                        Dim o As Integer = If(pos < n, SmallOrder(t(pos)), -1)
                        If o >= 0 Then
                            If o >= lastSmall Then Throw Fail.Parse("単位の順序が不正です", Nothing, NumtextErrorCodes.BadUnitOrder)
                            sec += If(d < 0, 1, d) * Num.Pow10(o)
                            lastSmall = o
                            pos += 1
                            anyTerm = True
                            Continue While
                        End If
                        If d >= 0 Then
                            sec += d
                            anyTerm = True
                        End If
                        Exit While
                    End While
                    If Not anyTerm Then Throw Fail.Parse("数字がありません", Nothing, NumtextErrorCodes.NotANumber)
                    Dim bo As Integer = If(pos < n, BigOrder(t(pos)), -1)
                    If bo >= 0 Then
                        If bo >= lastBig Then Throw Fail.Parse("単位の順序が不正です", Nothing, NumtextErrorCodes.BadUnitOrder)
                        total += sec * Num.Pow10(4 * bo)
                        lastBig = bo
                        pos += 1
                        If pos = n Then Exit While
                        Continue While
                    End If
                    total += sec
                    If pos <> n Then Throw Fail.Parse("読めない文字があります", Nothing, NumtextErrorCodes.NotANumber)
                    Exit While
                End While
                Return CLng(total)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookKanjiParse, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE</summary>
        Public Shared Function ToPositional(number As Long) As String
            Try
                Num.CheckLongArg(number)
                If number < 0 OrElse number >= 10000000000000000L Then Throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Dim s As String = Num.Str(number)
                Dim sb As New StringBuilder()
                For Each c As Char In s
                    sb.Append(Digits(AscW(c) - AscW("0"c)))
                Next
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookKanjiToPositional, New Object() {number})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>固定小数・負の金額・万億の形・単位の書き出しと換算</summary>
    Public NotInheritable Class Format

        Private Sub New()
        End Sub

        Private Shared ReadOnly UnitFactor As Long() = New Long() {1L, 1000L, 10000L, 1000000L, 10000000L, 100000000L}

        ''' <summary>固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。withComma なら整数部を 3 桁区切り</summary>
        Public Shared Function [Fixed](value As Long, scale As Integer, withComma As Boolean) As String
            Try
                Num.CheckLongArg(value)
                If scale < 0 OrElse scale > 18 Then Throw Fail.Invalid(Nothing, "小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.ScaleOutOfRange)
                Dim neg As Boolean = value < 0
                Dim s As String = BigInteger.Abs(New BigInteger(value)).ToString(CultureInfo.InvariantCulture).PadLeft(scale + 1, "0"c)
                Dim ip As String = If(scale > 0, s.Substring(0, s.Length - scale), s)
                Dim fp As String = If(scale > 0, s.Substring(s.Length - scale), "")
                If withComma Then ip = NumCore.Comma(BigInteger.Parse(ip, CultureInfo.InvariantCulture))
                Return If(neg, "-", "") & ip & If(scale > 0, "." & fp, "")
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatFixed, New Object() {value, scale, withComma})
                Throw
            End Try
        End Function

        ''' <summary>負の金額の書き方（3 桁区切りつき）。style: 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)。0 以上は符号なし</summary>
        Public Shared Function Negative(amount As Long, style As Integer) As String
            Try
                NumCore.CheckEnum(style, 4)
                Num.CheckLongArg(amount)
                Dim s As String = NumCore.Comma(BigInteger.Abs(New BigInteger(amount)))
                If amount >= 0 Then Return s
                Select Case style
                    Case 0
                        Return "-" & s
                    Case 1
                        Return "▲" & s
                    Case 2
                        Return "△" & s
                End Select
                Return "(" & s & ")"
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatNegative, New Object() {amount, style})
                Throw
            End Try
        End Function

        ''' <summary>3億5,000万 の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）</summary>
        Public Shared Function ManOku(amount As Long, style As Integer) As String
            Try
                NumCore.CheckEnum(style, 2)
                Num.CheckLongArg(amount)
                Dim a As Long = Math.Abs(amount)
                If a >= 10000000000000000L Then Throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Dim vals As Long() = New Long() {a \ 1000000000000L, (a \ 100000000L) Mod 10000L, (a \ 10000L) Mod 10000L, a Mod 10000L}
                Dim units As String() = New String() {"兆", "億", "万", ""}
                Dim sb As New StringBuilder()
                For i As Integer = 0 To 3
                    If vals(i) <> 0 Then sb.Append(NumCore.Comma(New BigInteger(vals(i)))).Append(units(i))
                Next
                Dim s As String = If(sb.Length = 0, "0", sb.ToString())
                If style = 1 Then s &= "円"
                Return If(amount < 0, "-", "") & s
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatManOku, New Object() {amount, style})
                Throw
            End Try
        End Function

        ''' <summary>金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円</summary>
        Public Shared Function ToUnit(amount As Long, unit As Integer, scale As Integer, rounding As Integer) As Long
            Try
                NumCore.CheckEnum(unit, 6)
                NumCore.CheckMode(rounding)
                Num.CheckLongArg(amount)
                If scale < 0 OrElse scale > 9 Then Throw Fail.Invalid(Nothing, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits)
                If BigInteger.Abs(amount) >= NumCore.AmountLimit Then Throw Fail.Range("金額が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Dim v As BigInteger = Num.RoundDiv(New BigInteger(amount) * Num.Pow10(scale), UnitFactor(unit), rounding)
                If BigInteger.Abs(v) >= NumCore.FixedLimit Then Throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Return CLng(v)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatToUnit, New Object() {amount, unit, scale, rounding})
                Throw
            End Try
        End Function

        ''' <summary>単位つきの固定小数（value・小数点以下 scale 桁）を円にする。ToUnit の逆</summary>
        Public Shared Function FromUnit(value As Long, scale As Integer, unit As Integer, rounding As Integer) As Long
            Try
                NumCore.CheckEnum(unit, 6)
                NumCore.CheckMode(rounding)
                Num.CheckLongArg(value)
                If scale < 0 OrElse scale > 9 Then Throw Fail.Invalid(Nothing, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits)
                If BigInteger.Abs(value) >= NumCore.FixedLimit Then Throw Fail.Range("値が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Dim v As BigInteger = Num.RoundDiv(New BigInteger(value) * UnitFactor(unit), Num.Pow10(scale), rounding)
                If BigInteger.Abs(v) >= NumCore.AmountLimit Then Throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Return CLng(v)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatFromUnit, New Object() {value, scale, unit, rounding})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>固定小数</summary>
    Public NotInheritable Class Fixed

        Private Sub New()
        End Sub

        ''' <summary>固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE</summary>
        Public Shared Function Rescale(value As Long, fromScale As Integer, toScale As Integer, rounding As Integer) As Long
            Try
                NumCore.CheckMode(rounding)
                Num.CheckLongArg(value)
                If fromScale < 0 OrElse fromScale > 18 OrElse toScale < 0 OrElse toScale > 18 Then
                    Throw Fail.Invalid(Nothing, "小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.ScaleOutOfRange)
                End If
                If BigInteger.Abs(value) >= NumCore.FixedLimit Then Throw Fail.Range("値が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Dim v As BigInteger
                If toScale >= fromScale Then
                    v = New BigInteger(value) * Num.Pow10(toScale - fromScale)
                Else
                    v = Num.RoundDiv(value, Num.Pow10(fromScale - toScale), rounding)
                End If
                If BigInteger.Abs(v) >= NumCore.FixedLimit Then Throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange)
                Return CLng(v)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumtextErrorCodes.LookFixedRescale, New Object() {value, fromScale, toScale, rounding})
                Throw
            End Try
        End Function
    End Class

End Namespace
