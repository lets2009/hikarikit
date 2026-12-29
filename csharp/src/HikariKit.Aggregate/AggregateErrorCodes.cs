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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookPeriodPeriodOf = "date,unit=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookPeriodListPeriods = "from,to,unit=,spec|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-BIZ-0019=3 HK-CALC-0001=0.1 HK-COM-0001=2 HK-COM-0002=0.1";
        internal const string LookPeriodByPeriod = "table,unit=,spec|HK-AGG-0001=0 HK-BIZ-0005=2 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookAgeAgeBand = "age,width=,open_from=|HK-AGG-0003=1 HK-AGG-0004=2 HK-AGG-0005=0 HK-AGG-0011=0";
        internal const string LookAgeByAgeBand = "births,asof,width=,open_from=|HK-AGG-0003=2 HK-AGG-0004=3 HK-CALC-0001=0.1 HK-COM-0002=0.1";
        internal const string LookHistogramBins = "values,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1";
        internal const string LookHistogramClassOf = "value,width,start,right=|HK-AGG-0007=1 HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-COM-0001=3";
        internal const string LookCrossCrosstab = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1";
        internal const string LookGroupGroupBy = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1";
    }
}
