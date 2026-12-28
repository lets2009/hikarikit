namespace MileageTechno.HikariKit.Numtext
{
    /// <summary>数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class NumtextErrorCodes
    {
        /// <summary>文字列が長すぎます</summary>
        public const string TextTooLong = "HK-NTEXT-0001";

        /// <summary>「¥」と「円」が両方あります</summary>
        public const string CurrencyMarkConflict = "HK-NTEXT-0002";

        /// <summary>符号が 2 つ以上あります</summary>
        public const string TooManySigns = "HK-NTEXT-0003";

        /// <summary>数字として読めません</summary>
        public const string NotANumber = "HK-NTEXT-0004";

        /// <summary>単位の順序が不正です</summary>
        public const string BadUnitOrder = "HK-NTEXT-0005";

        /// <summary>桁数が多すぎます</summary>
        public const string TooManyDigits = "HK-NTEXT-0006";

        /// <summary>値が扱える範囲の外です</summary>
        public const string ValueOutOfRange = "HK-NTEXT-0007";

        /// <summary>小数点以下の桁数が 0〜18 の外です</summary>
        public const string ScaleOutOfRange = "HK-NTEXT-0008";
    }
}
