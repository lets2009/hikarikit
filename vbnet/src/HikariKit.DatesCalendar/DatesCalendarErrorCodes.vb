Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.DatesCalendar

    ''' <summary>会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DatesCalendarErrorCodes

        ''' <summary>定義の項目の名前が不正です</summary>
        Public Const UnknownOrDuplicateName As String = "HK-CAL-0001"

        ''' <summary>定義の項目に「=」がありません</summary>
        Public Const MissingEquals As String = "HK-CAL-0002"

        ''' <summary>base か holiday の値が不正です</summary>
        Public Const BadBaseOrHoliday As String = "HK-CAL-0003"

        ''' <summary>毎週・第何曜日の指定が不正です</summary>
        Public Const BadWeeklyOrNth As String = "HK-CAL-0004"

        ''' <summary>毎年の休みの日付が不正です</summary>
        Public Const BadYearlyItem As String = "HK-CAL-0005"

        ''' <summary>dates・work の日付の指定が不正です</summary>
        Public Const BadDateItem As String = "HK-CAL-0006"

        ''' <summary>営業時間の指定が不正です</summary>
        Public Const BadHours As String = "HK-CAL-0007"

        ''' <summary>日時が YYYY-MM-DD HH:MM の形ではありません</summary>
        Public Const BadDatetime As String = "HK-CAL-0008"

        ''' <summary>分に負の数は渡せません</summary>
        Public Const NegativeMinutes As String = "HK-CAL-0009"

        ''' <summary>3,700 日探しても営業日がありません</summary>
        Public Const NoBusinessDayInLimit As String = "HK-CAL-0010"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookCalendarNormalize As String = "calendar|HK-CAL-0001=0 HK-CAL-0004=0"
        Friend Const LookCalendarIsBusinessDay As String = "date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookCalendarClosedReason As String = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookCalendarNextBusinessDay As String = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0"
        Friend Const LookCalendarPrevBusinessDay As String = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0"
        Friend Const LookCalendarAddBusinessDays As String = "date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0"
        Friend Const LookCalendarAdjust As String = "date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookCalendarCountBusinessDays As String = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1"
        Friend Const LookCalendarListBusinessDays As String = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0"
        Friend Const LookCalendarListClosedDays As String = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0"
        Friend Const LookCalendarBusinessDaysInMonth As String = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0"
        Friend Const LookCalendarNthBusinessDay As String = "year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2"
        Friend Const LookCalendarLastBusinessDay As String = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0"
        Friend Const LookCalendarAddBusinessMinutes As String = "datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1"
        Friend Const LookCalendarBusinessMinutesBetween As String = "from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1"
        Friend Const LookHolidaysListYear As String = "year=|HK-DATE-0001=0"
        Friend Const LookHolidaysListRange As String = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1"
        Friend Const LookHolidaysNextHoliday As String = "date|HK-COM-0002=0 HK-DATE-0001=0"

    End Module

End Namespace
