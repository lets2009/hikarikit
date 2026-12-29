namespace MileageTechno.HikariKit.Delta
{
    /// <summary>差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DeltaErrorCodes
    {
        /// <summary>比べる列がキーの列と重なっています</summary>
        public const string ColsOverlapKey = "HK-DELTA-0001";

        /// <summary>同じキーの行があります</summary>
        public const string DuplicateKey = "HK-DELTA-0002";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookDiffDiff = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffAdded = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffDeleted = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffChangedRows = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffSummary = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffChangedColumns = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
        internal const string LookDiffIsSame = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    }
}
