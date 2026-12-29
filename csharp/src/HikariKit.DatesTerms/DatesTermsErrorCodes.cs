namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DatesTermsErrorCodes
    {
        /// <summary>締め・支払い・期間・サイトの書き方が読み取れません</summary>
        public const string Unreadable = "HK-TERMS-0001";

        /// <summary>一緒に使えない名前が書かれています</summary>
        public const string SpecKeyNotAllowed = "HK-TERMS-0002";

        /// <summary>締め日・支払日の日が範囲の外です</summary>
        public const string BadClosingDay = "HK-TERMS-0003";

        /// <summary>期間・サイトの長さが不正です</summary>
        public const string BadTermLength = "HK-TERMS-0004";

        /// <summary>期間・サイトが長すぎます</summary>
        public const string TermTooLong = "HK-TERMS-0005";

        /// <summary>月度の名づけ方と締め日が合いません</summary>
        public const string NamingClosingDay = "HK-TERMS-0006";

        /// <summary>月の一覧が 1,200 か月を超えます</summary>
        public const string TooManyMonths = "HK-TERMS-0007";

        /// <summary>回数・個数が不正です</summary>
        public const string BadCount = "HK-TERMS-0008";

        /// <summary>更新の回数が 10,000 回を超えます</summary>
        public const string TooManyRenewals = "HK-TERMS-0009";

        /// <summary>調べる日が開始日より前です</summary>
        public const string OnBeforeStart = "HK-TERMS-0010";

        /// <summary>金額が負です</summary>
        public const string NegativeAmount = "HK-TERMS-0011";

        /// <summary>金額が 10^12 を超えます</summary>
        public const string AmountTooLarge = "HK-TERMS-0012";

        /// <summary>開始と終了が同じ月ではありません</summary>
        public const string NotSameMonth = "HK-TERMS-0013";

        /// <summary>その月に営業日がありません</summary>
        public const string NoBusinessDayInMonth = "HK-TERMS-0014";

        /// <summary>繰り返しの規則の種類か値が不正です</summary>
        public const string BadRule = "HK-TERMS-0015";

        /// <summary>探す範囲が広すぎます</summary>
        public const string SearchTooWide = "HK-TERMS-0016";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookTermsParse = "text|HK-TERMS-0001=0";
        internal const string LookTermsFormat = "text|HK-BIZ-0005=0 HK-BIZ-0018=0 HK-TERMS-0001=0";
        internal const string LookTermsClosingDate = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1";
        internal const string LookTermsClosingPeriod = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1";
        internal const string LookTermsClosingDates = "from_ym,to_ym,closing_day=|HK-CALC-0002=0.1 HK-TERMS-0003=2";
        internal const string LookTermsFiscalMonth = "date,closing_day=,naming=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0003=1";
        internal const string LookTermsFiscalMonthRange = "ym,closing_day=,naming=|HK-CALC-0002=0 HK-COM-0001=2 HK-TERMS-0003=1";
        internal const string LookTermsPaymentDate = "date,terms,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
        internal const string LookTermsPaymentDates = "from_ym,to_ym,terms,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CALC-0002=0.1 HK-COM-0001=4 HK-TERMS-0001=2";
        internal const string LookTermsBillDueDate = "date,site,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1";
        internal const string LookTermsProrate = "amount,from,to,basis=,mode=|HK-CALC-0007=1.2 HK-COM-0001=3.4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2";
        internal const string LookTermsProrateBusiness = "amount,from,to,calendar,mode=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0007=1.2 HK-COM-0001=4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2";
        internal const string LookTermsContractEnd = "start,term,first_day=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
        internal const string LookTermsWarrantyEnd = "delivery,term|HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
        internal const string LookTermsRenewalEnd = "start,term,n=,first_day=|HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1 HK-TERMS-0008=2 HK-TERMS-0009=2";
        internal const string LookTermsCurrentTerm = "start,term,on,first_day=|HK-COM-0001=3 HK-COM-0002=0.2 HK-DATE-0002=2 HK-TERMS-0001=1 HK-TERMS-0009=0.2 HK-TERMS-0010=0.2";
        internal const string LookTermsNoticeDeadline = "base,notice,end_mode=,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-COM-0001=2.4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1";
        internal const string LookTermsRecurNext = "rule,anchor,from,n=,calendar|HK-BIZ-0005=0 HK-BIZ-0014=3 HK-BIZ-0017=0 HK-BIZ-0018=0 HK-CAL-0001=4 HK-CAL-0003=4 HK-COM-0002=1.2 HK-DATE-0001=1.2 HK-DATE-0002=1.2 HK-TERMS-0008=3 HK-TERMS-0015=0";
    }
}
