namespace MileageTechno.HikariKit
{
    /// <summary>共通のエラー番号（各分野の DLL に取り込まれる内部用）。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    internal static class ComErrorCodes
    {
        /// <summary>区分の番号が表にありません</summary>
        public const string BadEnum = "HK-COM-0001";

        /// <summary>存在しない日付です</summary>
        public const string NoSuchDate = "HK-COM-0002";

        /// <summary>64 ビットの最小値は使えません</summary>
        public const string Int64Min = "HK-COM-0005";
    }
}
