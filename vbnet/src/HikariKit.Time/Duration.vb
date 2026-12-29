Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Time

    ''' <summary>時間（長さ）の読み書きと換算。時間は分の整数（0〜5,999,999 分＝99999 時間 59 分）。</summary>
    Public NotInheritable Class Duration

        Private Sub New()
        End Sub

        ''' <summary>時間の上限（99999 時間 59 分）</summary>
        Public Const DurMax As Long = 5999999L
        Private Const SecMax As Long = (DurMax + 1) * 60 - 1

        Private Shared Function DurationMinutes(text As String) As Long
            Dim s As String = TimeText.ReadText(text)
            Dim h As String = Nothing
            Dim mm As String = Nothing
            Dim hp As String = Nothing
            Dim rest As String = Nothing
            Dim ip As String = Nothing
            Dim fp As String = Nothing
            If s.IndexOf(":"c) >= 0 Then
                TimeText.Partition(s, ":", h, mm)
                If Not (h.Length >= 1 AndAlso h.Length <= 5 AndAlso TimeText.Digits(h) AndAlso mm.Length = 2 AndAlso TimeText.Digits(mm)) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                If TimeText.Val(mm) > 59 Then Throw Fail.Invalid(Nothing, "分は 00〜59 です", TimeErrorCodes.MinuteOver59)
                Return TimeText.Val(h) * 60 + TimeText.Val(mm)
            End If
            If s.IndexOf("時間", StringComparison.Ordinal) >= 0 Then
                TimeText.Partition(s, "時間", hp, rest)
                If hp.IndexOf("."c) >= 0 Then
                    TimeText.Partition(hp, ".", ip, fp)
                    If rest <> "" OrElse Not TimeText.Digits(ip) OrElse ip.Length > 5 OrElse Not TimeText.Digits(fp) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                    If fp.Length > 4 Then Throw Fail.Invalid(Nothing, "小数点以下は 4 桁までです", BizcoreErrorCodes.TooManyDecimals)
                    Dim d As Long = CLng(Num.Pow10(fp.Length))
                    Dim numer As Long = (TimeText.Val(ip) * d + TimeText.Val(fp)) * 60
                    If numer Mod d <> 0 Then Throw Fail.Invalid(Nothing, "分で割り切れません（丸めるなら from_decimal）", TimeErrorCodes.NotWholeMinute)
                    Return numer \ d
                End If
                If Not (TimeText.Digits(hp) AndAlso hp.Length <= 5) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                Dim hv As Long = TimeText.Val(hp)
                If rest = "" Then Return hv * 60
                If rest = "半" Then Return hv * 60 + 30
                If rest.EndsWith("分", StringComparison.Ordinal) AndAlso rest.Length - 1 >= 1 AndAlso rest.Length - 1 <= 2 _
                   AndAlso TimeText.Digits(rest.Substring(0, rest.Length - 1)) Then
                    Dim m As Long = TimeText.Val(rest.Substring(0, rest.Length - 1))
                    If m > 59 Then Throw Fail.Invalid(Nothing, "分は 0〜59 です", TimeErrorCodes.MinuteOver59)
                    Return hv * 60 + m
                End If
                Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
            End If
            If s.EndsWith("分", StringComparison.Ordinal) AndAlso s.Length - 1 >= 1 AndAlso s.Length - 1 <= 7 _
               AndAlso TimeText.Digits(s.Substring(0, s.Length - 1)) Then
                Dim v As Long = TimeText.Val(s.Substring(0, s.Length - 1))
                If v > DurMax Then Throw Fail.Range("時間が大きすぎます", TimeErrorCodes.DurationOutOfRange)
                Return v
            End If
            Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
        End Function

        ''' <summary>
        ''' 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
        ''' 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
        ''' </summary>
        Public Shared Function Parse(text As String) As Long
            Try
                Return DurationMinutes(text)       ' 99999 時間 59 分を超える形は DurationMinutes の中で !RANGE
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationParse, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分</summary>
        Public Shared Function Format(minutes As Long, style As Integer) As String
            Try
                If style < 0 OrElse style > 3 Then Throw Fail.Invalid(Nothing, "書き方の番号が不正です", ComErrorCodes.BadEnum)
                If minutes < 0 OrElse minutes > DurMax Then Throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange)
                Dim h As Long = minutes \ 60
                Dim m As Long = minutes Mod 60
                If style = 0 Then Return TimeText.S(h) & ":" & TimeText.Pad(m, 2)
                If style = 1 Then Return TimeText.Pad(h, 2) & ":" & TimeText.Pad(m, 2)
                If style = 2 Then Return TimeText.S(h) & "時間" & TimeText.S(m) & "分"
                If h = 0 Then Return TimeText.S(m) & "分"
                Return If(m = 0, TimeText.S(h) & "時間", TimeText.S(h) & "時間" & TimeText.S(m) & "分")
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationFormat, New Object() {minutes, style})
                Throw
            End Try
        End Function

        ''' <summary>分を小数の時間にする（例: 465 分 → <c>7.75</c>）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）</summary>
        Public Shared Function ToDecimal(minutes As Long, digits As Integer, mode As Integer) As String
            Try
                Num.CheckRoundMode(mode)
                If digits < 0 OrElse digits > 4 Then Throw Fail.Invalid(Nothing, "桁数は 0〜4 です", TimeErrorCodes.BadDecimalDigits)
                If minutes < 0 OrElse minutes > DurMax Then Throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange)
                Dim d As Long = CLng(Num.Pow10(digits))
                Dim v As Long = CLng(Num.RoundDiv(New BigInteger(minutes) * d, 60, mode))
                If digits = 0 Then Return TimeText.S(v)
                Return TimeText.S(v \ d) & "." & TimeText.Pad(v Mod d, digits)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationToDecimal, New Object() {minutes, digits, mode})
                Throw
            End Try
        End Function

        ''' <summary>小数の時間（<c>7.75</c>。全角数字も読む）を分にする。小数点以下は 4 桁まで</summary>
        Public Shared Function FromDecimal(text As String, mode As Integer) As Long
            Try
                Num.CheckRoundMode(mode)
                Dim s As String = TimeText.ReadText(text)
                Dim ip As String = Nothing
                Dim fp As String = Nothing
                Dim dot As Boolean = TimeText.Partition(s, ".", ip, fp)
                If Not TimeText.Digits(ip) OrElse (dot AndAlso Not TimeText.Digits(fp)) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                If fp.Length > 4 Then Throw Fail.Invalid(Nothing, "小数点以下は 4 桁までです", BizcoreErrorCodes.TooManyDecimals)
                If ip.Length > 5 Then Throw Fail.Range("時間が大きすぎます", TimeErrorCodes.DurationOutOfRange)
                Dim d As Long = CLng(Num.Pow10(fp.Length))
                Dim n As Long = (TimeText.Val(ip) * d + (If(dot, TimeText.Val(fp), 0L))) * 60
                Return CLng(Num.RoundDiv(n, d, mode))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationFromDecimal, New Object() {text, mode})
                Throw
            End Try
        End Function

        ''' <summary><c>H:MM:SS</c> を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID</summary>
        Public Shared Function HmsToSeconds(text As String) As Long
            Try
                Dim s As String = TimeText.ReadText(text)
                Dim parts As String() = s.Split(":"c)
                If parts.Length <> 3 Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                Dim h As String = parts(0)
                Dim m As String = parts(1)
                Dim sec As String = parts(2)
                If Not (h.Length >= 1 AndAlso h.Length <= 5 AndAlso TimeText.Digits(h) AndAlso m.Length = 2 AndAlso TimeText.Digits(m) AndAlso sec.Length = 2 AndAlso TimeText.Digits(sec)) Then
                    Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                End If
                If TimeText.Val(m) > 59 OrElse TimeText.Val(sec) > 59 Then Throw Fail.Invalid(Nothing, "分・秒は 00〜59 です", TimeErrorCodes.MinuteOver59)
                Return TimeText.Val(h) * 3600 + TimeText.Val(m) * 60 + TimeText.Val(sec)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationHmsToSeconds, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>秒を <c>H:MM:SS</c> にする。0〜359,999,999 秒の外は !RANGE</summary>
        Public Shared Function SecondsToHms(seconds As Long) As String
            Try
                If seconds < 0 OrElse seconds > SecMax Then Throw Fail.Range("秒は 0〜359999999 です", TimeErrorCodes.DurationOutOfRange)
                Return TimeText.S(seconds \ 3600) & ":" & TimeText.Pad(seconds \ 60 Mod 60, 2) & ":" & TimeText.Pad(seconds Mod 60, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationSecondsToHms, New Object() {seconds})
                Throw
            End Try
        End Function

        ''' <summary>分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）</summary>
        Public Shared Function RoundMinutes(minutes As Long, unit As Integer, mode As Integer) As Long
            Try
                Num.CheckRoundMode(mode)
                If unit < 1 OrElse unit > 1440 Then Throw Fail.Invalid(Nothing, "単位は 1〜1440 分です", TimeErrorCodes.BadRoundUnit)
                If minutes < 0 OrElse minutes > DurMax Then Throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange)
                Return CLng(Num.RoundDiv(minutes, unit, mode)) * unit
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationRoundMinutes, New Object() {minutes, unit, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
