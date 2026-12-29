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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookParseAmount = "text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0";
        internal const string LookParseFixed = "text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0";
        internal const string LookKanjiParse = "text|HK-NTEXT-0001=0 HK-NTEXT-0004=0";
        internal const string LookKanjiToPositional = "number|HK-COM-0005=0 HK-NTEXT-0007=0";
        internal const string LookFormatFixed = "value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1";
        internal const string LookFormatNegative = "amount,style=|HK-COM-0001=1 HK-COM-0005=0";
        internal const string LookFormatManOku = "amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0";
        internal const string LookFormatToUnit = "amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0";
        internal const string LookFormatFromUnit = "value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0";
        internal const string LookFixedRescale = "value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2";
    }
}
