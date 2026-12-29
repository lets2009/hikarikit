namespace MileageTechno.HikariKit.DatesText
{
    /// <summary>日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DatesTextErrorCodes
    {
        /// <summary>日付・年月の書き方が読み取れません</summary>
        public const string Unreadable = "HK-DTEXT-0001";

        /// <summary>日付と曜日が合いません</summary>
        public const string WeekdayMismatch = "HK-DTEXT-0002";

        /// <summary>表示形式の引用符が閉じていません</summary>
        public const string UnclosedQuote = "HK-DTEXT-0003";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookTextParseDate = "text|HK-COM-0002=0 HK-DTEXT-0001=0";
        internal const string LookTextFormatDate = "date,pattern|HK-COM-0002=0 HK-DATE-0003=0";
        internal const string LookTextFormatRange = "from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1";
        internal const string LookTextParseYearMonth = "text|HK-DTEXT-0001=0";
        internal const string LookTextFormatYearMonth = "ym,style=|HK-CALC-0002=0 HK-COM-0001=1";
    }
}
