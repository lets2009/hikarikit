namespace MileageTechno.HikariKit.Codemap
{
    /// <summary>コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class CodemapErrorCodes
    {
        /// <summary>default が指定されていません</summary>
        public const string MissingDefault = "HK-CMAP-0001";

        /// <summary>変換表の行が 2 列ありません</summary>
        public const string ShortMapRow = "HK-CMAP-0002";

        /// <summary>変換表にないコードです</summary>
        public const string CodeNotFound = "HK-CMAP-0003";

        /// <summary>同じコードに別のコードが対応しています</summary>
        public const string ConflictingMapping = "HK-CMAP-0004";

        /// <summary>空のコードがあります</summary>
        public const string BlankCodeInMap = "HK-CMAP-0005";

        /// <summary>つなぐ相手がありません</summary>
        public const string UnmatchedMiddle = "HK-CMAP-0006";

        /// <summary>コードの一覧が多すぎます</summary>
        public const string ListTooLong = "HK-CMAP-0007";
    }
}
