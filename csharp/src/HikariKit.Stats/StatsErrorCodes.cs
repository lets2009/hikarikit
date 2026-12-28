namespace MileageTechno.HikariKit.Stats
{
    /// <summary>統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class StatsErrorCodes
    {
        /// <summary>分位の位置が正しくありません</summary>
        public const string BadQuantilePosition = "HK-STATS-0001";

        /// <summary>2 つの一覧の件数が違います</summary>
        public const string CountMismatch = "HK-STATS-0002";

        /// <summary>重みが負です</summary>
        public const string NegativeWeight = "HK-STATS-0003";
    }
}
