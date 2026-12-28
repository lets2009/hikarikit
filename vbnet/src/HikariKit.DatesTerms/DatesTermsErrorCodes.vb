Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DatesTermsErrorCodes

        ''' <summary>締め・支払い・期間・サイトの書き方が読み取れません</summary>
        Public Const Unreadable As String = "HK-TERMS-0001"

        ''' <summary>一緒に使えない名前が書かれています</summary>
        Public Const SpecKeyNotAllowed As String = "HK-TERMS-0002"

        ''' <summary>締め日・支払日の日が範囲の外です</summary>
        Public Const BadClosingDay As String = "HK-TERMS-0003"

        ''' <summary>期間・サイトの長さが不正です</summary>
        Public Const BadTermLength As String = "HK-TERMS-0004"

        ''' <summary>期間・サイトが長すぎます</summary>
        Public Const TermTooLong As String = "HK-TERMS-0005"

        ''' <summary>月度の名づけ方と締め日が合いません</summary>
        Public Const NamingClosingDay As String = "HK-TERMS-0006"

        ''' <summary>月の一覧が 1,200 か月を超えます</summary>
        Public Const TooManyMonths As String = "HK-TERMS-0007"

        ''' <summary>回数・個数が不正です</summary>
        Public Const BadCount As String = "HK-TERMS-0008"

        ''' <summary>更新の回数が 10,000 回を超えます</summary>
        Public Const TooManyRenewals As String = "HK-TERMS-0009"

        ''' <summary>調べる日が開始日より前です</summary>
        Public Const OnBeforeStart As String = "HK-TERMS-0010"

        ''' <summary>金額が負です</summary>
        Public Const NegativeAmount As String = "HK-TERMS-0011"

        ''' <summary>金額が 10^12 を超えます</summary>
        Public Const AmountTooLarge As String = "HK-TERMS-0012"

        ''' <summary>開始と終了が同じ月ではありません</summary>
        Public Const NotSameMonth As String = "HK-TERMS-0013"

        ''' <summary>その月に営業日がありません</summary>
        Public Const NoBusinessDayInMonth As String = "HK-TERMS-0014"

        ''' <summary>繰り返しの規則の種類か値が不正です</summary>
        Public Const BadRule As String = "HK-TERMS-0015"

        ''' <summary>探す範囲が広すぎます</summary>
        Public Const SearchTooWide As String = "HK-TERMS-0016"

    End Module

End Namespace
