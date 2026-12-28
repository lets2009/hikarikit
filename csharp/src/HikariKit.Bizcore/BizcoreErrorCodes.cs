namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class BizcoreErrorCodes
    {
        /// <summary>答えが 64 ビットの整数に入りません</summary>
        public const string Int64Overflow = "HK-BIZ-0001";

        /// <summary>割る数が 0 以下です</summary>
        public const string BadDivisor = "HK-BIZ-0002";

        /// <summary>負の数の平方根は求められません</summary>
        public const string NegativeSqrt = "HK-BIZ-0004";

        /// <summary>整数として読めません</summary>
        public const string NotInteger = "HK-BIZ-0005";

        /// <summary>整数が決められた範囲の外です</summary>
        public const string IntegerNotAllowed = "HK-BIZ-0006";

        /// <summary>整数が大きすぎます</summary>
        public const string IntegerTooLarge = "HK-BIZ-0007";

        /// <summary>小数として読めません</summary>
        public const string NotDecimal = "HK-BIZ-0008";

        /// <summary>小数点以下の桁が多すぎます</summary>
        public const string TooManyDecimals = "HK-BIZ-0009";

        /// <summary>整数部の桁が多すぎます</summary>
        public const string TooManyIntDigits = "HK-BIZ-0010";

        /// <summary>小数の桁が多すぎます</summary>
        public const string DecimalTooLong = "HK-BIZ-0011";

        /// <summary>spec の小数の指定が不正です</summary>
        public const string BadDecimalSpec = "HK-BIZ-0012";

        /// <summary>値が大きすぎます</summary>
        public const string ValueTooLarge = "HK-BIZ-0013";

        /// <summary>件数が多すぎます</summary>
        public const string TooManyItems = "HK-BIZ-0014";

        /// <summary>表の行が多すぎます</summary>
        public const string TooManyRows = "HK-BIZ-0015";

        /// <summary>小数点以下の桁数の指定が 0〜9 の外です</summary>
        public const string BadDigits = "HK-BIZ-0016";

        /// <summary>spec の書き方が不正です</summary>
        public const string SpecSyntax = "HK-BIZ-0017";

        /// <summary>spec の名前が不正です</summary>
        public const string SpecUnknownName = "HK-BIZ-0018";

        /// <summary>spec に必要な名前がありません</summary>
        public const string SpecMissingName = "HK-BIZ-0019";
    }
}
