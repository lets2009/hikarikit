Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Money

    ''' <summary>金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module MoneyErrorCodes

        ''' <summary>金額が扱える範囲の外です</summary>
        Public Const AmountOutOfRange As String = "HK-MONEY-0001"

        ''' <summary>税率が 0〜100 の外です</summary>
        Public Const RateOutOfRange As String = "HK-MONEY-0002"

        ''' <summary>割る数が 0 以下です</summary>
        Public Const DenominatorNotPositive As String = "HK-MONEY-0003"

        ''' <summary>漢数字・大字にできる範囲の外です</summary>
        Public Const KanjiOutOfRange As String = "HK-MONEY-0004"

        ''' <summary>領収書の金額が扱える範囲の外です</summary>
        Public Const ReceiptAmountOutOfRange As String = "HK-MONEY-0005"

        ''' <summary>表の欄が整数ではありません</summary>
        Public Const CellNotInteger As String = "HK-MONEY-0006"

    End Module

End Namespace
