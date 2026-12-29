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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookTotalColumnHash = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0";
        internal const string LookTotalColumnHashOrdered = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0";
        internal const string LookTotalRowHash = "cells,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1";
        internal const string LookTotalTableHash = "table,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1";
        internal const string LookTotalTableHashOrdered = "table,options|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-MIG-0001=1 HK-MIG-0007=0 HK-MIG-0025=0";
        internal const string LookTotalColumnSum = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0.2";
        internal const string LookTotalGroupTotals = "table,key=,value,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-MIG-0003=1.2 HK-MIG-0004=1.2 HK-MIG-0007=0 HK-MIG-0025=0";
        internal const string LookTotalControlTotals = "table,spec,options|HK-BIZ-0005=2 HK-BIZ-0017=1.2 HK-BIZ-0018=1.2 HK-MIG-0025=0.2 HK-RECON-0002=1";
        internal const string LookTotalCompareTotals = "before,after|HK-RECON-0004=0.1";
        internal const string LookTotalUnmatchedRows = "before,after,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2";
        internal const string LookTotalBlockHashes = "table,size=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0001=2 HK-RECON-0005=1 HK-RECON-0006=1";
    }
}
