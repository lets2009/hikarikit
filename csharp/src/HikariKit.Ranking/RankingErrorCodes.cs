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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookRankRank = "values,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2";
        internal const string LookRankRankTable = "table,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2 HK-RANK-0001=0";
        internal const string LookRankTopN = "table,n=,order=,with_ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0002=1 HK-RANK-0009=1";
        internal const string LookRankPercentRank = "values,value,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3";
        internal const string LookRankDeviationScore = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
        internal const string LookAbcClassify = "table,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-RANK-0001=0 HK-RANK-0005=0";
        internal const string LookAbcSummary = "result,digits=,mode=|HK-BIZ-0002=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0007=0";
        internal const string LookAbcParetoCount = "values,pct|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-RANK-0005=0 HK-RANK-0008=1";
    }
}
