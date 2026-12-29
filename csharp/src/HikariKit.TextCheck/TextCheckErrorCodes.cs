namespace MileageTechno.HikariKit.TextCheck
{
    /// <summary>文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class TextCheckErrorCodes
    {
        /// <summary>flags の値が範囲の外です</summary>
        public const string BadFlags = "HK-TCHK-0001";

        /// <summary>1 文字ではありません</summary>
        public const string NotOneChar = "HK-TCHK-0002";

        /// <summary>水準が 1・2 以外です</summary>
        public const string BadLevel = "HK-TCHK-0003";

        /// <summary>郵便番号の形ではありません</summary>
        public const string BadPostalFormat = "HK-TCHK-0004";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookKindIsZenkakuKana = "input,flags=|HK-TCHK-0001=1";
        internal const string LookKindIsHankakuKana = "input,flags=|HK-TCHK-0001=1";
        internal const string LookKindIsHiragana = "input,flags=|HK-TCHK-0001=1";
        internal const string LookKindIsAlnum = "input,width=|HK-COM-0001=1";
        internal const string LookKindIsDigits = "input,width=|HK-COM-0001=1";
        internal const string LookKindJisLevel = "char|HK-TCHK-0002=0";
        internal const string LookKindIsJisX0208 = "input,max_level=,single_byte=|HK-TCHK-0003=1";
        internal const string LookKindFindControl = "input,flags=|HK-TCHK-0001=1";
        internal const string LookKindIsPostalCode = "input,style=|HK-COM-0001=1";
        internal const string LookKindFormatPostalCode = "input,hyphen=|HK-TCHK-0004=0";
        internal const string LookKindIsKanaName = "input,kind=,sep=|HK-COM-0001=1.2";
        internal const string LookCleanTrim = "input,scope=,mode=|HK-COM-0001=1.2";
        internal const string LookCleanSqueezeSpaces = "input,scope=,keep=|HK-COM-0001=1.2";
        internal const string LookCleanNormalizeNewline = "input,style=|HK-COM-0001=1";
        internal const string LookCleanRemoveControl = "input,flags=|HK-TCHK-0001=1";
    }
}
