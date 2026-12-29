Option Strict On
Option Explicit On
Option Infer On

Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding

Namespace MileageTechno.HikariKit.Fixed

    ''' <summary>埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める</summary>
    Public NotInheritable Class Pad

        Private Sub New()
        End Sub

        Private Shared Function FillWidth(fill As String) As Integer
            Dim f As Integer() = CodePoints.ToArray(fill)
            If f.Length <> 1 Then Throw Fail.Invalid(Nothing, "埋め文字は 1 文字です", FixedErrorCodes.BadFillLength)
            Dim wd As Integer? = Cp932.CharWidth(f(0))
            If Not wd.HasValue Then Throw Fail.Invalid(Nothing, "埋め文字が CP932 に無い文字です", FixedErrorCodes.FillNotInCp932)
            Return wd.Value
        End Function

        Private Shared Function DoPad(s As String, width As Long, fill As String, overflow As Integer, other As Integer, left As Boolean) As String
            Limits.OtherOk(other)
            Limits.WidthArg(width)
            If overflow <> 0 AndAlso overflow <> 1 Then Throw Fail.Invalid(Nothing, "あふれたときの扱いが不正です", ComErrorCodes.BadEnum)
            Dim fw As Integer = FillWidth(fill)
            Dim cps As Integer() = CodePoints.ToArray(s)
            Dim n As Long = Limits.ByteLength(cps, other)
            Dim body As String = s
            If n > width Then
                If overflow = 0 Then Throw Fail.Range("幅を超えています", FixedErrorCodes.ValueTooLong)
                Dim k As Integer = Limits.TruncateCount(cps, width, other)
                body = CodePoints.FromArray(cps, 0, k)
                n = Limits.ByteLength(CodePoints.ToArray(body), other)
            End If
            Dim remain As Long = width - n
            Dim padding As New StringBuilder()
            Dim cnt As Long = remain \ fw
            For i As Long = 0 To cnt - 1
                padding.Append(fill)
            Next
            If remain Mod fw <> 0 Then padding.Append(" "c)          ' 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
            Return If(left, padding.ToString() & body, body & padding.ToString())
        End Function

        ''' <summary>左に寄せて右を fill で埋める（幅は CP932 のバイト）</summary>
        Public Shared Function Ljust(s As String, width As Long, fill As String, overflow As Integer, other As Integer) As String
            Try
                Return DoPad(s, width, fill, overflow, other, False)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookPadLjust, New Object() {s, width, fill, overflow, other})
                Throw
            End Try
        End Function

        ''' <summary>右に寄せて左を fill で埋める</summary>
        Public Shared Function Rjust(s As String, width As Long, fill As String, overflow As Integer, other As Integer) As String
            Try
                Return DoPad(s, width, fill, overflow, other, True)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookPadRjust, New Object() {s, width, fill, overflow, other})
                Throw
            End Try
        End Function

        ''' <summary>数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID</summary>
        Public Shared Function ZeroPad(n As Long, width As Long, sign As Integer) As String
            Try
                Limits.WidthArg(width)
                If sign <> 0 AndAlso sign <> 1 Then Throw Fail.Invalid(Nothing, "符号の扱いが不正です", ComErrorCodes.BadEnum)
                If width < 1 Then Throw Fail.Invalid(Nothing, "幅は 1 以上です", FixedErrorCodes.BadWidth)
                If n < 0 Then
                    If sign = 0 Then Throw Fail.Invalid(Nothing, "負の数です", FixedErrorCodes.NegativeNotAllowed)
                    Dim d As String = BigInteger.Negate(New BigInteger(n)).ToString(System.Globalization.CultureInfo.InvariantCulture)
                    If d.Length + 1 > width Then Throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow)
                    Return "-" & New String("0"c, CInt(width - 1 - d.Length)) & d
                End If
                Dim e As String = Num.Str(n)
                If e.Length > width Then Throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow)
                Return New String("0"c, CInt(width - e.Length)) & e
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookPadZeroPad, New Object() {n, width, sign})
                Throw
            End Try
        End Function
    End Class

End Namespace
