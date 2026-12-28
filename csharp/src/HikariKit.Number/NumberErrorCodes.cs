namespace MileageTechno.HikariKit.Number
{
    /// <summary>番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class NumberErrorCodes
    {
        /// <summary>検査用数字の元の桁が不正です</summary>
        public const string BadDigits = "HK-NUM-0001";

        /// <summary>GTIN の桁数が不正です</summary>
        public const string BadGtinLength = "HK-NUM-0002";

        /// <summary>公的コードの元の桁が不正です</summary>
        public const string BadPublicCodeBody = "HK-NUM-0003";

        /// <summary>電話番号として整形できません</summary>
        public const string CannotFormatPhone = "HK-NUM-0004";

        /// <summary>郵便番号として整形できません</summary>
        public const string CannotFormatPostal = "HK-NUM-0005";
    }
}
