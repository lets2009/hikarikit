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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookMapNormalizeKey = "code,fold=|HK-COM-0001=1";
        internal const string LookMapApply = "code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2";
        internal const string LookMapApplyAll = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1";
        internal const string LookMapApplyColumn = "table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1";
        internal const string LookMapCheck = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
        internal const string LookMapFindCycles = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
        internal const string LookMapManyToOne = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
        internal const string LookMapOneToMany = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
        internal const string LookMapInvert = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0";
        internal const string LookMapUnmapped = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1";
        internal const string LookMapUnused = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1";
        internal const string LookMapCompose = "a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0";
    }
}
