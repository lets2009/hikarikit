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

    End Module

End Namespace
