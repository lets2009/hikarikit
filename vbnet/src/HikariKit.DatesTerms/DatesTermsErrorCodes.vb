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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookTermsParse As String = "text|HK-TERMS-0001=0"
        Friend Const LookTermsFormat As String = "text|HK-BIZ-0005=0 HK-BIZ-0018=0 HK-TERMS-0001=0"
        Friend Const LookTermsClosingDate As String = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1"
        Friend Const LookTermsClosingPeriod As String = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1"
        Friend Const LookTermsClosingDates As String = "from_ym,to_ym,closing_day=|HK-CALC-0002=0.1 HK-TERMS-0003=2"
        Friend Const LookTermsFiscalMonth As String = "date,closing_day=,naming=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0003=1"
        Friend Const LookTermsFiscalMonthRange As String = "ym,closing_day=,naming=|HK-CALC-0002=0 HK-COM-0001=2 HK-TERMS-0003=1"
        Friend Const LookTermsPaymentDate As String = "date,terms,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1"
        Friend Const LookTermsPaymentDates As String = "from_ym,to_ym,terms,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CALC-0002=0.1 HK-COM-0001=4 HK-TERMS-0001=2"
        Friend Const LookTermsBillDueDate As String = "date,site,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1"
        Friend Const LookTermsProrate As String = "amount,from,to,basis=,mode=|HK-CALC-0007=1.2 HK-COM-0001=3.4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2"
        Friend Const LookTermsProrateBusiness As String = "amount,from,to,calendar,mode=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0007=1.2 HK-COM-0001=4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2"
        Friend Const LookTermsContractEnd As String = "start,term,first_day=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1"
        Friend Const LookTermsWarrantyEnd As String = "delivery,term|HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1"
        Friend Const LookTermsRenewalEnd As String = "start,term,n=,first_day=|HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1 HK-TERMS-0008=2 HK-TERMS-0009=2"
        Friend Const LookTermsCurrentTerm As String = "start,term,on,first_day=|HK-COM-0001=3 HK-COM-0002=0.2 HK-DATE-0002=2 HK-TERMS-0001=1 HK-TERMS-0009=0.2 HK-TERMS-0010=0.2"
        Friend Const LookTermsNoticeDeadline As String = "base,notice,end_mode=,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-COM-0001=2.4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1"
        Friend Const LookTermsRecurNext As String = "rule,anchor,from,n=,calendar|HK-BIZ-0005=0 HK-BIZ-0014=3 HK-BIZ-0017=0 HK-BIZ-0018=0 HK-CAL-0001=4 HK-CAL-0003=4 HK-COM-0002=1.2 HK-DATE-0001=1.2 HK-DATE-0002=1.2 HK-TERMS-0008=3 HK-TERMS-0015=0"

    End Module

End Namespace
