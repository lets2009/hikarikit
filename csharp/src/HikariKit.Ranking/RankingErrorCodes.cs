namespace MileageTechno.HikariKit.Ranking
{
    /// <summary>順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class RankingErrorCodes
    {
        /// <summary>表の行の列が足りません</summary>
        public const string RowTooShort = "HK-RANK-0001";

        /// <summary>上位の件数が負です</summary>
        public const string TopNNegative = "HK-RANK-0002";

        /// <summary>百分率の小数点以下が 2 桁を超えています</summary>
        public const string PercentTooManyDecimals = "HK-RANK-0003";

        /// <summary>ABC 分析の境目が正しくありません</summary>
        public const string BadAbcBoundary = "HK-RANK-0004";

        /// <summary>金額が負です</summary>
        public const string NegativeAmount = "HK-RANK-0005";

        /// <summary>金額の合計が 0 です</summary>
        public const string TotalZero = "HK-RANK-0006";

        /// <summary>ABC 分析の結果の形ではありません</summary>
        public const string BadClassifyResult = "HK-RANK-0007";

        /// <summary>累積構成比が正しくありません</summary>
        public const string BadParetoPercent = "HK-RANK-0008";

        /// <summary>上位の件数が多すぎます</summary>
        public const string TopNTooLarge = "HK-RANK-0009";
    }
}
