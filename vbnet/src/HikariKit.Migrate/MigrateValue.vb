Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Migrate

    ''' <summary>項目の値 1 つの変換（関数 id <c>migrate.value.*</c>）: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し</summary>
    Public NotInheritable Class MigrateValue

        Private Sub New()
        End Sub

        Private Shared Sub NeedMode4(m As Integer)
            If m < 0 OrElse m > 3 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
        End Sub

        ''' <summary>空のゆれ（空・NULL・-・n/a など）かどうか調べる</summary>
        Public Shared Function IsBlank(t As String) As Boolean
            Return MigrateCore.IsBlank(t)
        End Function

        ''' <summary>真偽のゆれ（1・Y・有・○ など）を真偽にする。空なら null</summary>
        Public Shared Function ParseBool(t As String) As Boolean?
            Try
                Return MigrateCore.ParseBool(t)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueParseBool, New Object() {t})
                Throw
            End Try
        End Function

        ''' <summary>数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 末尾の 0 を落とす</summary>
        Public Shared Function ParseNumber(t As String, mode As Integer) As String
            Try
                If mode < 0 OrElse mode > 2 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                Dim d As DecNum = MigrateCore.ReadNumber(t, mode)
                Return MigrateCore.FmtDec(d.V, d.S)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueParseNumber, New Object() {t, mode})
                Throw
            End Try
        End Function

        ''' <summary>小数点以下の桁数をそろえる（端数処理 mode を選ぶ）</summary>
        Public Shared Function SetScale(t As String, scale As Integer, mode As Integer) As String
            Try
                If scale < 0 OrElse scale > 18 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                NeedMode4(mode)
                Dim d As DecNum = MigrateCore.ReadNumber(t, 0)
                Dim r As BigInteger = MigrateCore.Rescale(d.V, d.S, scale, mode)
                If MigrateCore.NDigits(r) > MigrateCore.MaxDigits Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.NumberTooLong)
                Return MigrateCore.FmtDec(r, scale)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSetScale, New Object() {t, scale, mode})
                Throw
            End Try
        End Function

        ''' <summary>DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）</summary>
        Public Shared Function FitDecimal(t As String, prec As Integer, scale As Integer, mode As Integer) As String
            Try
                If prec < 1 OrElse prec > MigrateCore.MaxDigits OrElse scale < 0 OrElse scale > prec Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                NeedMode4(mode)
                Dim d As DecNum = MigrateCore.ReadNumber(t, 0)
                Dim r As BigInteger = MigrateCore.Rescale(d.V, d.S, scale, mode)
                ' 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
                Dim ip As BigInteger = BigInteger.Abs(r) / Num.Pow10(scale)
                Dim len As Integer = If(ip.IsZero, 0, ip.ToString(CultureInfo.InvariantCulture).Length)
                If len > prec - scale Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.DecimalOverflow)
                Return MigrateCore.FmtDec(r, scale)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitDecimal, New Object() {t, prec, scale, mode})
                Throw
            End Try
        End Function

        ''' <summary>整数の型（8・16・32・64 ビット）に収まるか確かめる</summary>
        Public Shared Function FitInt(t As String, bits As Integer, isSigned As Boolean) As String
            Try
                If bits <> 8 AndAlso bits <> 16 AndAlso bits <> 32 AndAlso bits <> 64 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                Dim d As DecNum = MigrateCore.ReadNumber(t, 1)
                Dim lo As BigInteger
                Dim hi As BigInteger
                If isSigned Then
                    lo = BigInteger.Negate(BigInteger.One << (bits - 1))
                    hi = (BigInteger.One << (bits - 1)) - 1
                Else
                    lo = BigInteger.Zero
                    hi = (BigInteger.One << bits) - 1
                End If
                If d.V < lo OrElse d.V > hi Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.IntOverflow)
                Return Num.Str(d.V)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitInt, New Object() {t, bits, isSigned})
                Throw
            End Try
        End Function

        ''' <summary>文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）</summary>
        Public Shared Function Length(t As String, unit As Integer) As Integer
            Try
                If unit < 0 OrElse unit > 2 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                MigrateCore.SurrogateFree(t)
                Return MigrateCore.TextLength(t, unit)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueLength, New Object() {t, unit})
                Throw
            End Try
        End Function

        ''' <summary>文字列を上限の長さに切る（mode 0）／誤りにする（mode 1）</summary>
        Public Shared Function FitText(t As String, mx As Integer, unit As Integer, mode As Integer) As String
            Try
                If mx < 1 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                If mx > MigrateCore.MaxLen Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge)
                If unit < 0 OrElse unit > 2 OrElse mode < 0 OrElse mode > 1 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                MigrateCore.SurrogateFree(t)
                Dim cps As Integer() = CodePoints.ToArray(t)
                Dim lens As Integer() = New Integer(cps.Length - 1) {}
                For i As Integer = 0 To cps.Length - 1
                    lens(i) = MigrateCore.CharLen(cps(i), unit)      ' CP932 で表せない文字があれば、長さの判定より先に !INVALID
                Next
                Dim total As Long = 0
                Dim k As Integer = 0
                While k < cps.Length AndAlso total + lens(k) <= mx
                    total += lens(k)
                    k += 1
                End While
                If k < cps.Length AndAlso mode = 1 Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.TextTooLong)
                Return CodePoints.FromArray(cps, 0, k)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitText, New Object() {t, mx, unit, mode})
                Throw
            End Try
        End Function

        ''' <summary>決まった幅まで詰める（side 0 は左に fill を足す＝ゼロ埋めなど・1 は右）</summary>
        Public Shared Function Pad(t As String, w As Integer, fill As String, side As Integer) As String
            Try
                If w < 0 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                If w > MigrateCore.MaxLen Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge)
                If CodePoints.Length(fill) <> 1 OrElse (side <> 0 AndAlso side <> 1) Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                Dim n As Integer = CodePoints.Length(t)
                If n >= w Then Return t
                Dim sb As New StringBuilder()
                For i As Integer = 0 To w - n - 1
                    sb.Append(fill)
                Next
                Return If(side = 0, sb.ToString() & t, t & sb.ToString())
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValuePad, New Object() {t, w, fill, side})
                Throw
            End Try
        End Function

        ''' <summary>文字列を切り出す（1 始まり・文字単位）</summary>
        Public Shared Function Substr(t As String, start As Integer, ln As Integer) As String
            Try
                If start < 1 OrElse ln < 0 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                If start > MigrateCore.MaxLen OrElse ln > MigrateCore.MaxLen Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge)
                Dim cps As Integer() = CodePoints.ToArray(t)
                Dim fromIdx As Integer = start - 1
                If fromIdx >= cps.Length Then Return ""
                Dim cnt As Integer = Math.Min(ln, cps.Length - fromIdx)
                Return CodePoints.FromArray(cps, fromIdx, cnt)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSubstr, New Object() {t, start, ln})
                Throw
            End Try
        End Function

        ''' <summary>区切り文字で分けて n 番目を取る（1 始まり。無ければ空）</summary>
        Public Shared Function SplitPart(t As String, delim As String, idx As Integer) As String
            Try
                If delim.Length = 0 OrElse idx < 1 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                If idx > MigrateCore.MaxLen Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge)
                Dim parts As String() = t.Split(New String() {delim}, StringSplitOptions.None)
                Return If(idx <= parts.Length, parts(idx - 1), "")
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSplitPart, New Object() {t, delim, idx})
                Throw
            End Try
        End Function
    End Class

End Namespace
