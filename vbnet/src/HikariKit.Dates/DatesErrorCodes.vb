Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DatesErrorCodes

        ''' <summary>祝日の表にない年です</summary>
        Public Const HolidayYearOutOfRange As String = "HK-DATE-0001"

        ''' <summary>日付が扱える範囲の外です</summary>
        Public Const DateOutOfRange As String = "HK-DATE-0002"

        ''' <summary>和暦で扱えない年です</summary>
        Public Const WarekiOutOfRange As String = "HK-DATE-0003"

        ''' <summary>その元号の期間にない日です</summary>
        Public Const OutsideEra As String = "HK-DATE-0004"

        ''' <summary>和暦の年が不正です</summary>
        Public Const BadEraYear As String = "HK-DATE-0005"

        ''' <summary>和暦として読めません</summary>
        Public Const WarekiUnreadable As String = "HK-DATE-0006"

        ''' <summary>基準日が生年月日より前です</summary>
        Public Const BaseBeforeBirth As String = "HK-DATE-0007"

        ''' <summary>営業日が見つかりません</summary>
        Public Const NoBusinessDay As String = "HK-DATE-0008"

        ''' <summary>締め日・支払日の指定が不正です</summary>
        Public Const BadPaymentTerms As String = "HK-DATE-0009"

        ''' <summary>何番目か、月の指定が不正です</summary>
        Public Const BadNthOrMonth As String = "HK-DATE-0010"

        ''' <summary>年が 1〜9999 の外です</summary>
        Public Const YearOutOfRange As String = "HK-DATE-0011"

        ''' <summary>その月に、指定した番目の営業日はありません</summary>
        Public Const NotEnoughBusinessDays As String = "HK-DATE-0012"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookWarekiFormat As String = "date,style=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookWarekiParse As String = "text|HK-DATE-0006=0"
        Friend Const LookHolidaysNameOf As String = "date|HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookHolidaysIsHoliday As String = "date|HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookBusinessCalendarIsBusinessDay As String = "date|HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookBusinessCalendarAddBusinessDays As String = "date,n=|HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0"
        Friend Const LookBusinessCalendarAdjust As String = "date,mode=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0"
        Friend Const LookBusinessCalendarCountBusinessDays As String = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1"
        Friend Const LookBusinessCalendarPaymentDate As String = "date,closing_day=,months_after=,pay_day=,mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-DATE-0009=1.2.3"
        Friend Const LookBusinessCalendarNthBusinessDayOfMonth As String = "year=,month=,n=|HK-DATE-0010=1.2 HK-DATE-0011=0 HK-DATE-0012=2"
        Friend Const LookAgesAge As String = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1"
        Friend Const LookAgesSchoolEntryYear As String = "birth|HK-COM-0002=0"

    End Module

End Namespace
