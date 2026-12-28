namespace MileageTechno.HikariKit.Delta
{
    /// <summary>差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DeltaErrorCodes
    {
        /// <summary>比べる列がキーの列と重なっています</summary>
        public const string ColsOverlapKey = "HK-DELTA-0001";

        /// <summary>同じキーの行があります</summary>
        public const string DuplicateKey = "HK-DELTA-0002";
    }
}
