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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookConvertApplyReplaceTable = "input,map|HK-ENC-0001=1";
        internal const string LookUtf8Decode = "data|HK-ENC-0003=0";
        internal const string LookUtf16Encode = "input,endian=,bom=|HK-COM-0001=1";
        internal const string LookUtf16Decode = "data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0";
        internal const string LookCp932Encode = "input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0";
        internal const string LookCp932FindUnconvertible = "input,map|HK-ENC-0001=1";
        internal const string LookCp932Decode = "data,on_error=|HK-COM-0001=1 HK-ENC-0007=0";
        internal const string LookEbcdicEncode = "input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0";
        internal const string LookEbcdicDecode = "data,ccsid=,on_error=|HK-COM-0001=1.2";
        internal const string LookEbcdicFindUnconvertible = "input,ccsid=|HK-COM-0001=1";
        internal const string LookEbcdicIsValid = "data,ccsid=|HK-COM-0001=1";
        internal const string LookCustomCheckTable = "table|HK-ENC-0008=0";
        internal const string LookCustomEncode = "input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1";
        internal const string LookCustomDecode = "data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1";
    }
}
