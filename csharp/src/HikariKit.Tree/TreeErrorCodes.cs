namespace MileageTechno.HikariKit.Tree
{
    /// <summary>階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class TreeErrorCodes
    {
        /// <summary>行の形が不正です</summary>
        public const string BadRow = "HK-TREE-0001";

        /// <summary>id の重複か循環があります</summary>
        public const string DupOrCycle = "HK-TREE-0002";

        /// <summary>表に無い id です</summary>
        public const string UnknownId = "HK-TREE-0003";

        /// <summary>番号が長すぎます</summary>
        public const string OutlineTooLong = "HK-TREE-0004";
    }
}
