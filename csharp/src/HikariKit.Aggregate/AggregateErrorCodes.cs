namespace MileageTechno.HikariKit.Aggregate
{
    /// <summary>期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class AggregateErrorCodes
    {
        /// <summary>表の行の列が足りません</summary>
        public const string RowTooShort = "HK-AGG-0001";

        /// <summary>月度の名前の付け方と締め日が合いません</summary>
        public const string BadNamingClosing = "HK-AGG-0002";

        /// <summary>年齢階級の幅が 1〜100 の外です</summary>
        public const string BadBandWidth = "HK-AGG-0003";

        /// <summary>「何歳以上」とまとめる年齢が正しくありません</summary>
        public const string BadOpenFrom = "HK-AGG-0004";

        /// <summary>年齢が負です</summary>
        public const string AgeNegative = "HK-AGG-0005";

        /// <summary>基準日より後の生年月日があります</summary>
        public const string BirthAfterBaseDate = "HK-AGG-0006";

        /// <summary>階級の幅が 0 以下です</summary>
        public const string BadClassWidth = "HK-AGG-0007";

        /// <summary>集計方法が sum か count ではありません</summary>
        public const string BadAgg = "HK-AGG-0008";

        /// <summary>並び順が first か asc ではありません</summary>
        public const string BadOrder = "HK-AGG-0009";

        /// <summary>期間が長すぎます</summary>
        public const string PeriodTooLong = "HK-AGG-0010";

        /// <summary>年齢が 200 を超えています</summary>
        public const string AgeTooLarge = "HK-AGG-0011";

        /// <summary>階級の数が多すぎます</summary>
        public const string TooManyClasses = "HK-AGG-0012";
    }
}
