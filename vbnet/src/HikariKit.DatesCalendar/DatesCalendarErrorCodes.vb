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

    End Module

End Namespace
