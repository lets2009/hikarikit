Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc

Namespace MileageTechno.HikariKit.Time

    ''' <summary>日時（<c>YYYY-MM-DD HH:MM</c>）の足し引き（System.DateTime と紛れないよう ClockDateTime）。0001-01-01 00:00〜9999-12-31 23:59。関数 id は time.datetime.*。</summary>
    Public NotInheritable Class ClockDateTime

        Private Sub New()
        End Sub

        Private Const AddLimit As Long = 10000000000L

        ''' <summary>サロゲートペア（UTF-16 で 2 つ）を 1 文字に数える（長さと位置を、手本の 1 文字ずつの数え方にそろえる）。日時としては読めない文字なので、1 文字の別の文字に置く</summary>
        Private Shared Function OneCharPairs(s As String) As String
            Dim any As Boolean = False
            For Each ch As Char In s
                If Char.IsHighSurrogate(ch) Then
                    any = True
                    Exit For
                End If
            Next
            If Not any Then Return s
            Dim sb As New System.Text.StringBuilder(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                If Char.IsHighSurrogate(s(i)) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    sb.Append(ChrW(&HFFFD))
                    i += 1
                Else
                    sb.Append(s(i))
                End If
                i += 1
            End While
            Return sb.ToString()
        End Function

        Private Shared Function ParseDt(s As String) As Long
            s = OneCharPairs(s)
            If s.Length <> 16 OrElse s(10) <> " "c OrElse s(13) <> ":"c OrElse Not TimeText.Digits(s.Substring(11, 2)) OrElse Not TimeText.Digits(s.Substring(14)) Then
                Throw Fail.Invalid(Nothing, "YYYY-MM-DD HH:MM の形ではありません", TimeErrorCodes.DatetimeFormat)
            End If
            Dim n As Long = DateCore.ParseIso(s.Substring(0, 10))
            Dim h As Long = TimeText.Val(s.Substring(11, 2))
            Dim m As Long = TimeText.Val(s.Substring(14))
            If h > 23 OrElse m > 59 Then Throw Fail.Invalid(Nothing, "時刻が不正です", TimeErrorCodes.BadDatetimeTime)
            Return n * 1440 + h * 60 + m
        End Function

        ''' <summary>日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE</summary>
        Public Shared Function AddMinutes(datetimeText As String, minutes As Long) As String
            Try
                Dim t As Long = ParseDt(datetimeText)
                If minutes > AddLimit OrElse minutes < -AddLimit Then Throw Fail.Range("分が大きすぎます", TimeErrorCodes.AddMinutesTooLarge)
                t += minutes
                Dim n As Long = DateCore.FloorDiv(t, 1440)
                Dim hm As Long = DateCore.FloorMod(t, 1440)
                If n < DateCore.MinOrd OrElse n > DateCore.MaxOrd Then Throw Fail.Range("日時が範囲の外です", TimeErrorCodes.DatetimeOutOfRange)
                Return DateCore.FmtDate(n) & " " & TimeText.Pad(hm \ 60, 2) & ":" & TimeText.Pad(hm Mod 60, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDatetimeAddMinutes, New Object() {datetimeText, minutes})
                Throw
            End Try
        End Function

        ''' <summary>2 つの日時の間の分（終了 − 開始。終了が前なら負）</summary>
        Public Shared Function DiffMinutes(fromDatetime As String, toDatetime As String) As Long
            Try
                Dim a As Long = ParseDt(fromDatetime)
                Dim b As Long = ParseDt(toDatetime)
                Return b - a
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TimeErrorCodes.LookDatetimeDiffMinutes, New Object() {fromDatetime, toDatetime})
                Throw
            End Try
        End Function
    End Class

End Namespace
