namespace MileageTechno.HikariKit.Allocate
{
    /// <summary>按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class AllocateErrorCodes
    {
        /// <summary>数量の小数点以下が 3 桁を超えています</summary>
        public const string QtyTooManyDecimals = "HK-ALLOC-0001";

        /// <summary>負の値は使えません</summary>
        public const string NegativeValue = "HK-ALLOC-0002";

        /// <summary>数量が 0 以下です</summary>
        public const string QtyNotPositive = "HK-ALLOC-0003";

        /// <summary>金額が 0 以上の整数ではありません</summary>
        public const string AmountNotNonnegInteger = "HK-ALLOC-0004";

        /// <summary>表が空です</summary>
        public const string TableEmpty = "HK-ALLOC-0005";

        /// <summary>受払の行の形が正しくありません</summary>
        public const string BadLedgerRow = "HK-ALLOC-0006";

        /// <summary>加重平均の件数・桁数が正しくありません</summary>
        public const string WeightedArgsInvalid = "HK-ALLOC-0007";

        /// <summary>数量の合計が 0 です</summary>
        public const string QtyTotalZero = "HK-ALLOC-0008";

        /// <summary>平均単価の桁数が 0〜6 の外です</summary>
        public const string PriceScaleOutOfRange = "HK-ALLOC-0009";

        /// <summary>払出が在庫より多いです</summary>
        public const string IssueMoreThanStock = "HK-ALLOC-0010";

        /// <summary>払出数量が正しくありません</summary>
        public const string IssueQtyInvalid = "HK-ALLOC-0011";

        /// <summary>値引きの率が 100 を超えています</summary>
        public const string DiscountRateOver100 = "HK-ALLOC-0012";

        /// <summary>値引きの額が正しくありません</summary>
        public const string DiscountAmountInvalid = "HK-ALLOC-0013";

        /// <summary>利益率（または桁数）が正しくありません</summary>
        public const string MarginInvalid = "HK-ALLOC-0014";

        /// <summary>値入率（または桁数）が正しくありません</summary>
        public const string MarkupInvalid = "HK-ALLOC-0015";

        /// <summary>重みが正しくありません</summary>
        public const string WeightsInvalid = "HK-ALLOC-0016";

        /// <summary>人数が 1 より小さいです</summary>
        public const string PeopleLessThan1 = "HK-ALLOC-0017";

        /// <summary>明細・値引きが正しくありません</summary>
        public const string LinesDiscountInvalid = "HK-ALLOC-0018";

        /// <summary>明細・税率が正しくありません</summary>
        public const string LinesTaxInvalid = "HK-ALLOC-0019";

        /// <summary>金額が扱える範囲の外です</summary>
        public const string AmountOutOfRange = "HK-ALLOC-0020";

        /// <summary>結果が扱える範囲の外です</summary>
        public const string ResultOutOfRange = "HK-ALLOC-0021";

        /// <summary>在庫の数量・金額が扱える範囲の外です</summary>
        public const string StockOutOfRange = "HK-ALLOC-0022";

        /// <summary>合計が扱える範囲の外です</summary>
        public const string SumOutOfRange = "HK-ALLOC-0023";

        /// <summary>調整した値が負になります</summary>
        public const string AdjustedNegative = "HK-ALLOC-0024";

        /// <summary>人数が多すぎます</summary>
        public const string PeopleTooMany = "HK-ALLOC-0025";
    }
}
