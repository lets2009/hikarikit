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
    }
}
