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
    }
}
