namespace MileageTechno.HikariKit.Ratio
{
    /// <summary>比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class RatioErrorCodes
    {
        /// <summary>負の値は使えません</summary>
        public const string NegativeValue = "HK-RATIO-0001";

        /// <summary>2 つの一覧の件数が違います</summary>
        public const string CountMismatch = "HK-RATIO-0002";

        /// <summary>表の行の列が足りません</summary>
        public const string RowTooShort = "HK-RATIO-0003";

        /// <summary>期の書き方が正しくありません</summary>
        public const string BadPeriodText = "HK-RATIO-0004";

        /// <summary>期の月が 1〜12 の外です</summary>
        public const string BadPeriodMonth = "HK-RATIO-0005";

        /// <summary>期の書き方がそろっていません</summary>
        public const string PeriodStyleMixed = "HK-RATIO-0006";

        /// <summary>同じ期が 2 回あります</summary>
        public const string DuplicatePeriod = "HK-RATIO-0007";

        /// <summary>遡る期数が 1〜1200 の外です</summary>
        public const string BadLag = "HK-RATIO-0008";

        /// <summary>移動平均の窓が 1〜100000 の外です</summary>
        public const string BadWindow = "HK-RATIO-0009";

        /// <summary>基準の位置が正しくありません</summary>
        public const string BadBasePosition = "HK-RATIO-0010";

        /// <summary>0000 年は扱えません</summary>
        public const string YearZero = "HK-RATIO-0011";
    }
}
