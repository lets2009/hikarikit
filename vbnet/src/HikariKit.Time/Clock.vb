Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Time

    ''' <summary>時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。時刻は <c>HH:MM</c> の文字列。</summary>
    Public NotInheritable Class Clock

        Private Sub New()
        End Sub

        ''' <summary>時刻の上限（47:59 を 0:00 からの分で）</summary>
        Public Const ClockMax As Long = 2879L
        Private Const AddLimit As Long = 10000000L

        ''' <summary><c>HH:MM</c>（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE</summary>
        Public Shared Function ClockMinutes(text As String) As Long
            If text.Length <> 5 OrElse text(2) <> ":"c OrElse Not TimeText.Digits(text.Substring(0, 2)) OrElse Not TimeText.Digits(text.Substring(3)) Then
                Throw Fail.Invalid(Nothing, "HH:MM の形ではありません", TimeErrorCodes.ClockFormat)
            End If
            Dim h As Long = TimeText.Val(text.Substring(0, 2))
            Dim m As Long = TimeText.Val(text.Substring(3))
            If m > 59 Then Throw Fail.Invalid(Nothing, "分は 00〜59 です", TimeErrorCodes.MinuteOver59)
            If h > 47 Then Throw Fail.Range("時は 00〜47 です", TimeErrorCodes.ClockHourOutOfRange)
            Return h * 60 + m
        End Function

        ''' <summary>0:00 からの分を <c>HH:MM</c> にする（範囲は確かめない）</summary>
        Public Shared Function FormatClock(t As Long) As String
            Return TimeText.Pad(t \ 60, 2) & ":" & TimeText.Pad(t Mod 60, 2)
        End Function

        ''' <summary>
        ''' 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を <c>HH:MM</c> にする。
        ''' 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
        ''' </summary>
        Public Shared Function Parse(text As String) As String
            Try
                Dim s As String = TimeText.ReadText(text)
                Dim ampm As Integer = -1
                If s.StartsWith("午前", StringComparison.Ordinal) Then
                    ampm = 0
                    s = s.Substring(2)
                ElseIf s.StartsWith("午後", StringComparison.Ordinal) Then
                    ampm = 1
                    s = s.Substring(2)
                End If
                Dim hh As Long
                Dim m As Long
                Dim h As String = Nothing
                Dim mm As String = Nothing
                Dim rest As String = Nothing
                If s.IndexOf(":"c) >= 0 Then
                    TimeText.Partition(s, ":", h, mm)
                    If Not (h.Length >= 1 AndAlso h.Length <= 2 AndAlso TimeText.Digits(h) AndAlso mm.Length = 2 AndAlso TimeText.Digits(mm)) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                    hh = TimeText.Val(h)
                    m = TimeText.Val(mm)
                ElseIf s.IndexOf("時"c) >= 0 Then
                    TimeText.Partition(s, "時", h, rest)
                    If Not (h.Length >= 1 AndAlso h.Length <= 2 AndAlso TimeText.Digits(h)) Then Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                    hh = TimeText.Val(h)
                    If rest = "" Then
                        m = 0
                    ElseIf rest = "半" Then
                        m = 30
                    ElseIf rest.EndsWith("分", StringComparison.Ordinal) AndAlso rest.Length - 1 >= 1 AndAlso rest.Length - 1 <= 2 _
                           AndAlso TimeText.Digits(rest.Substring(0, rest.Length - 1)) Then
                        m = TimeText.Val(rest.Substring(0, rest.Length - 1))
                    Else
                        Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                    End If
                ElseIf s.Length = 4 AndAlso TimeText.Digits(s) AndAlso ampm < 0 Then
                    hh = TimeText.Val(s.Substring(0, 2))
                    m = TimeText.Val(s.Substring(2))
                Else
                    Throw Fail.Parse("読み取れません", Nothing, TimeErrorCodes.Unreadable)
                End If
                If m > 59 Then Throw Fail.Invalid(Nothing, "分は 00〜59 です", TimeErrorCodes.MinuteOver59)
                If ampm >= 0 Then
                    If hh > 11 Then Throw Fail.Invalid(Nothing, "午前・午後は 0〜11 時です", TimeErrorCodes.BadAmpmHour)
                    hh += 12 * ampm
                ElseIf hh > 47 Then
                    Throw Fail.Range("時は 00〜47 です", TimeErrorCodes.ClockHourOutOfRange)
                End If
                Return FormatClock(hh * 60 + m)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockParse, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）</summary>
        Public Shared Function Format(time As String, style As Integer) As String
            Try
                If style < 0 OrElse style > 4 Then Throw Fail.Invalid(Nothing, "書き方の番号が不正です", ComErrorCodes.BadEnum)
                Dim t As Long = ClockMinutes(time)
                Dim h As Long = t \ 60
                Dim m As Long = t Mod 60
                If style = 0 Then Return TimeText.Pad(h, 2) & ":" & TimeText.Pad(m, 2)
                If style = 1 Then Return TimeText.S(h) & ":" & TimeText.Pad(m, 2)
                If style = 2 Then Return TimeText.S(h) & "時" & TimeText.S(m) & "分"
                If style = 3 Then
                    If m = 0 Then Return TimeText.S(h) & "時"
                    If m = 30 Then Return TimeText.S(h) & "時半"
                    Return TimeText.S(h) & "時" & TimeText.S(m) & "分"
                End If
                If h >= 24 Then Throw Fail.Range("午前・午後は 24 時未満だけです", TimeErrorCodes.AmpmNotAllowed)
                Return If(h < 12, "午前", "午後") & TimeText.S(h Mod 12) & "時" & TimeText.S(m) & "分"
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockFormat, New Object() {time, style})
                Throw
            End Try
        End Function

        ''' <summary>時刻を 0:00 からの分にする（00:00〜47:59）</summary>
        Public Shared Function ToMinutes(time As String) As Long
            Try
                Return ClockMinutes(time)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockToMinutes, New Object() {time})
                Throw
            End Try
        End Function

        ''' <summary>0:00 からの分（0〜2879）を時刻にする。外は !RANGE</summary>
        Public Shared Function FromMinutes(minutes As Long) As String
            Try
                If minutes < 0 OrElse minutes > ClockMax Then Throw Fail.Range("分は 0〜2879 です", TimeErrorCodes.ClockResultOutOfRange)
                Return FormatClock(minutes)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockFromMinutes, New Object() {minutes})
                Throw
            End Try
        End Function

        ''' <summary>2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす</summary>
        Public Shared Function DiffMinutes(fromTime As String, toTime As String, overnight As Boolean) As Long
            Try
                Dim x As Long = ClockMinutes(fromTime)
                Dim y As Long = ClockMinutes(toTime)
                If y < x Then
                    If Not overnight Then Throw Fail.Invalid(Nothing, "終了が開始より前です", TimeErrorCodes.TimePeriodReversed)
                    Return y + 1440 - x
                End If
                Return y - x
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockDiffMinutes, New Object() {fromTime, toTime, overnight})
                Throw
            End Try
        End Function

        ''' <summary>時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE</summary>
        Public Shared Function AddMinutes(time As String, minutes As Long) As String
            Try
                Dim t As Long = ClockMinutes(time)
                If minutes > AddLimit OrElse minutes < -AddLimit Then Throw Fail.Range("分が大きすぎます", TimeErrorCodes.AddMinutesTooLarge)
                Dim r As Long = t + minutes
                If r < 0 OrElse r > ClockMax Then Throw Fail.Range("結果が 00:00〜47:59 の外です", TimeErrorCodes.ClockResultOutOfRange)
                Return FormatClock(r)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockAddMinutes, New Object() {time, minutes})
                Throw
            End Try
        End Function

        ''' <summary>2 つの時間帯の重なる分。開始が終了より後なら !INVALID</summary>
        Public Shared Function OverlapMinutes(aFrom As String, aTo As String, bFrom As String, bTo As String) As Long
            Try
                Dim x1 As Long = ClockMinutes(aFrom)
                Dim x2 As Long = ClockMinutes(aTo)
                Dim y1 As Long = ClockMinutes(bFrom)
                Dim y2 As Long = ClockMinutes(bTo)
                If x1 > x2 OrElse y1 > y2 Then Throw Fail.Invalid(Nothing, "開始が終了より後です", TimeErrorCodes.TimePeriodReversed)
                Return Math.Max(0L, Math.Min(x2, y2) - Math.Max(x1, y1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookClockOverlapMinutes, New Object() {aFrom, aTo, bFrom, bTo})
                Throw
            End Try
        End Function
    End Class

End Namespace
