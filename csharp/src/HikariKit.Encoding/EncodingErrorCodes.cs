namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class EncodingErrorCodes
    {
        /// <summary>置き換え表の書き方が不正です</summary>
        public const string BadReplaceTable = "HK-ENC-0001";

        /// <summary>表の項目が多すぎます</summary>
        public const string TableTooLarge = "HK-ENC-0002";

        /// <summary>UTF-8 として読めないバイトがあります</summary>
        public const string BadUtf8 = "HK-ENC-0003";

        /// <summary>UTF-16 として読めないバイトがあります</summary>
        public const string BadUtf16 = "HK-ENC-0004";

        /// <summary>先頭に BOM がありません</summary>
        public const string NoBom = "HK-ENC-0005";

        /// <summary>変換できない文字があります</summary>
        public const string CharNotConvertible = "HK-ENC-0006";

        /// <summary>読めないバイトがあります</summary>
        public const string BadBytes = "HK-ENC-0007";

        /// <summary>変換表の書き方が不正です</summary>
        public const string BadConversionTable = "HK-ENC-0008";
    }
}
