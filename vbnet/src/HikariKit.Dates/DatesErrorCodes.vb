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

    End Module

End Namespace
