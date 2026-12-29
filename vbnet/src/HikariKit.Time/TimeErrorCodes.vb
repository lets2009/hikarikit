Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Time

    ''' <summary>時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module TimeErrorCodes

        ''' <summary>時刻が HH:MM の形ではありません</summary>
        Public Const ClockFormat As String = "HK-TIME-0001"

        ''' <summary>分・秒が 00〜59 の外です</summary>
        Public Const MinuteOver59 As String = "HK-TIME-0002"

        ''' <summary>時が 00〜47 の外です</summary>
        Public Const ClockHourOutOfRange As String = "HK-TIME-0003"

        ''' <summary>時刻・時間の書き方が読み取れません</summary>
        Public Const Unreadable As String = "HK-TIME-0004"

        ''' <summary>午前・午後の時が 0〜11 の外です</summary>
        Public Const BadAmpmHour As String = "HK-TIME-0005"

        ''' <summary>24 時以上は午前・午後で表せません</summary>
        Public Const AmpmNotAllowed As String = "HK-TIME-0006"

        ''' <summary>小数点以下の桁数が 0〜4 の外です</summary>
        Public Const BadDecimalDigits As String = "HK-TIME-0007"

        ''' <summary>丸める単位が 1〜1440 分の外です</summary>
        Public Const BadRoundUnit As String = "HK-TIME-0008"

        ''' <summary>分・結果が 00:00〜47:59 の外です</summary>
        Public Const ClockResultOutOfRange As String = "HK-TIME-0009"

        ''' <summary>足す分の絶対値が大きすぎます</summary>
        Public Const AddMinutesTooLarge As String = "HK-TIME-0010"

        ''' <summary>終了が開始より前です</summary>
        Public Const TimePeriodReversed As String = "HK-TIME-0011"

        ''' <summary>時間が 99999 時間 59 分の外です</summary>
        Public Const DurationOutOfRange As String = "HK-TIME-0012"

        ''' <summary>小数の時間が分で割り切れません</summary>
        Public Const NotWholeMinute As String = "HK-TIME-0013"

        ''' <summary>日時が YYYY-MM-DD HH:MM の形ではありません</summary>
        Public Const DatetimeFormat As String = "HK-TIME-0014"

        ''' <summary>日時の時刻が不正です</summary>
        Public Const BadDatetimeTime As String = "HK-TIME-0015"

        ''' <summary>日時が範囲の外です</summary>
        Public Const DatetimeOutOfRange As String = "HK-TIME-0016"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookClockParse As String = "text|HK-TIME-0004=0"
        Friend Const LookClockFormat As String = "time,style=|HK-COM-0001=1 HK-TIME-0001=0"
        Friend Const LookClockToMinutes As String = "time|HK-TIME-0001=0"
        Friend Const LookClockFromMinutes As String = "minutes|HK-COM-0005=0 HK-TIME-0009=0"
        Friend Const LookClockDiffMinutes As String = "from,to,overnight=|HK-TIME-0001=0.1"
        Friend Const LookClockAddMinutes As String = "time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1"
        Friend Const LookClockOverlapMinutes As String = "a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3"
        Friend Const LookDurationParse As String = "text|HK-TIME-0004=0"
        Friend Const LookDurationFormat As String = "minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0"
        Friend Const LookDurationToDecimal As String = "minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0"
        Friend Const LookDurationFromDecimal As String = "text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0"
        Friend Const LookDurationHmsToSeconds As String = "text|HK-TIME-0004=0"
        Friend Const LookDurationSecondsToHms As String = "seconds|HK-COM-0005=0 HK-TIME-0012=0"
        Friend Const LookDurationRoundMinutes As String = "minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0"
        Friend Const LookDatetimeAddMinutes As String = "datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0"
        Friend Const LookDatetimeDiffMinutes As String = "from,to|HK-TIME-0014=0.1"

    End Module

End Namespace
