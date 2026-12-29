namespace MileageTechno.HikariKit.Hiercode
{
    /// <summary>階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class HiercodeErrorCodes
    {
        /// <summary>段の桁数の指定が不正です</summary>
        public const string BadWidths = "HK-HCODE-0001";

        /// <summary>区切り文字の指定が不正です</summary>
        public const string BadSep = "HK-HCODE-0002";

        /// <summary>使う文字の指定が不正です</summary>
        public const string BadChars = "HK-HCODE-0003";

        /// <summary>コードが空です</summary>
        public const string CodeEmpty = "HK-HCODE-0004";

        /// <summary>コードの長さが不正です</summary>
        public const string BadCodeLength = "HK-HCODE-0005";

        /// <summary>段の数が不正です</summary>
        public const string BadLevelCount = "HK-HCODE-0006";

        /// <summary>段の書き方が不正です</summary>
        public const string BadSegment = "HK-HCODE-0007";

        /// <summary>段が 0 です</summary>
        public const string ZeroSegment = "HK-HCODE-0008";

        /// <summary>段の数が多すぎます</summary>
        public const string TooManyLevels = "HK-HCODE-0009";

        /// <summary>段の桁数に入りません</summary>
        public const string SegmentOverflow = "HK-HCODE-0010";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookCodeValidate = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1";
        internal const string LookCodeLevel = "code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0";
        internal const string LookCodeSegments = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0";
        internal const string LookCodeJoin = "segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0";
        internal const string LookCodeParent = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0";
        internal const string LookCodeAncestors = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0";
        internal const string LookCodeIsAncestor = "a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1";
        internal const string LookCodeSort = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0";
        internal const string LookCodeToTable = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0";
        internal const string LookCodeFromTable = "table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
        internal const string LookCodeNextSibling = "codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1";
    }
}
