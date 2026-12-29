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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookValueIsDecimal = "text,precision=,scale=|HK-VALID-0002=1.2";
        internal const string LookValueIsDate = "text,mode=|HK-COM-0001=1";
        internal const string LookValueIsTime = "text,mode=|HK-COM-0001=1";
        internal const string LookValueIsPostal = "text,mode=|HK-COM-0001=1";
        internal const string LookValueIsEmail = "text,mode=|HK-COM-0001=1";
        internal const string LookValueIsCharset = "text,classes=|HK-VALID-0003=1";
        internal const string LookValueMatchesMask = "text,mask|HK-VALID-0001=1";
        internal const string LookValueCompareDecimal = "a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1";
        internal const string LookRuleCheckValue = "text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2";
        internal const string LookRuleCheckRules = "rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0";
        internal const string LookTableCheck = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1";
        internal const string LookTableSummary = "errors|HK-VALID-0010=0";
        internal const string LookTableFindDuplicates = "table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1";
        internal const string LookTableCheckRef = "table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3";
        internal const string LookTableCheckRows = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1";
        internal const string LookTableCheckSum = "detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2";
    }
}
