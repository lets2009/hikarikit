namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DoitsuErrorCodes
    {
        /// <summary>spec の書き方が不正です</summary>
        public const string SpecSyntax = "HK-DOITSU-0001";

        /// <summary>spec の名前が不正です</summary>
        public const string BadSpecName = "HK-DOITSU-0002";

        /// <summary>spec に fields がありません</summary>
        public const string MissingFields = "HK-DOITSU-0003";

        /// <summary>fields の書き方が不正です</summary>
        public const string BadFields = "HK-DOITSU-0004";

        /// <summary>fields が多すぎます</summary>
        public const string TooManyFields = "HK-DOITSU-0005";

        /// <summary>threshold が 1〜100 の外です</summary>
        public const string BadThreshold = "HK-DOITSU-0006";

        /// <summary>block の書き方が不正です</summary>
        public const string BadBlock = "HK-DOITSU-0007";

        /// <summary>block が多すぎます</summary>
        public const string TooManyBlocks = "HK-DOITSU-0008";

        /// <summary>max_pairs が 1〜10000000 の外です</summary>
        public const string BadMaxPairs = "HK-DOITSU-0009";

        /// <summary>比べる組の数が上限を超えています</summary>
        public const string TooManyPairs = "HK-DOITSU-0010";

        /// <summary>列の番号が表の幅を超えています</summary>
        public const string ColumnBeyondWidth = "HK-DOITSU-0011";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookScorePair = "a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2";
        internal const string LookClusterGroup = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0";
        internal const string LookClusterPairs = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0";
    }
}
