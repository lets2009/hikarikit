namespace MileageTechno.HikariKit.Validate
{
    /// <summary>入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class ValidateErrorCodes
    {
        /// <summary>マスクの指定が不正です</summary>
        public const string BadMask = "HK-VALID-0001";

        /// <summary>DECIMAL の桁数の指定が不正です</summary>
        public const string BadDecimalSpec = "HK-VALID-0002";

        /// <summary>文字の種類の指定が不正です</summary>
        public const string BadCharsetClasses = "HK-VALID-0003";

        /// <summary>検査の種類がありません</summary>
        public const string UnknownRule = "HK-VALID-0004";

        /// <summary>検査の引数が不正です</summary>
        public const string BadRuleParam = "HK-VALID-0005";

        /// <summary>規則の行が多すぎます</summary>
        public const string TooManyRules = "HK-VALID-0006";

        /// <summary>規則の行の形が不正です</summary>
        public const string BadRuleRow = "HK-VALID-0007";

        /// <summary>キーの列の指定が不正です</summary>
        public const string BadKeyColumns = "HK-VALID-0008";

        /// <summary>キーの列の数が合いません</summary>
        public const string KeyColumnCountMismatch = "HK-VALID-0009";

        /// <summary>誤りの一覧の番号が数字ではありません</summary>
        public const string BadErrorList = "HK-VALID-0010";

        /// <summary>合計の突き合わせの列の指定が不正です</summary>
        public const string BadSumColumn = "HK-VALID-0011";
    }
}
