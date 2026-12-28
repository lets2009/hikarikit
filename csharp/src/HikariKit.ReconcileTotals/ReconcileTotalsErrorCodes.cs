namespace MileageTechno.HikariKit.ReconcileTotals
{
    /// <summary>移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class ReconcileTotalsErrorCodes
    {
        /// <summary>空のセルがあります</summary>
        public const string BlankNumber = "HK-RECON-0001";

        /// <summary>コントロールトータルの指定が不正です</summary>
        public const string BadControlSpec = "HK-RECON-0002";

        /// <summary>行の列数が多すぎます</summary>
        public const string RowTooWide = "HK-RECON-0003";

        /// <summary>コントロールトータルの列が数字ではありません</summary>
        public const string BadTotalColumn = "HK-RECON-0004";

        /// <summary>区間の行数が 1 未満です</summary>
        public const string BadBlockSize = "HK-RECON-0005";

        /// <summary>区間の行数が多すぎます</summary>
        public const string BlockSizeTooLarge = "HK-RECON-0006";
    }
}
