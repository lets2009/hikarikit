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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookBasicCount = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicSum = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicMin = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicMax = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicRange = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicMean = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
        internal const string LookBasicMedian = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
        internal const string LookBasicMode = "values,tie=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1";
        internal const string LookBasicModes = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
        internal const string LookBasicQuantile = "values,p,method=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0001=1";
        internal const string LookBasicIqr = "values,method=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
        internal const string LookBasicVariance = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
        internal const string LookBasicStddev = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
        internal const string LookBasicCovariance = "xs,ys,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0002=0.1";
        internal const string LookBasicWeightedMean = "values,weights,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3 HK-STATS-0002=0.1 HK-STATS-0003=1";
        internal const string LookBasicSqrt = "value,digits=,mode=|HK-BIZ-0004=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
        internal const string LookBasicRound = "value,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
    }
}
