Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.DatesText

    ''' <summary>日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DatesTextErrorCodes

        ''' <summary>日付・年月の書き方が読み取れません</summary>
        Public Const Unreadable As String = "HK-DTEXT-0001"

        ''' <summary>日付と曜日が合いません</summary>
        Public Const WeekdayMismatch As String = "HK-DTEXT-0002"

        ''' <summary>表示形式の引用符が閉じていません</summary>
        Public Const UnclosedQuote As String = "HK-DTEXT-0003"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookTextParseDate As String = "text|HK-COM-0002=0 HK-DTEXT-0001=0"
        Friend Const LookTextFormatDate As String = "date,pattern|HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookTextFormatRange As String = "from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1"
        Friend Const LookTextParseYearMonth As String = "text|HK-DTEXT-0001=0"
        Friend Const LookTextFormatYearMonth As String = "ym,style=|HK-CALC-0002=0 HK-COM-0001=1"

    End Module

End Namespace
