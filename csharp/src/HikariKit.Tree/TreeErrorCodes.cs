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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookTreeCheck = "table|HK-TREE-0001=0";
        internal const string LookTreeHasCycle = "table|HK-TREE-0001=0";
        internal const string LookTreeCycleMembers = "table|HK-TREE-0001=0";
        internal const string LookTreeRoots = "table|HK-TREE-0001=0 HK-TREE-0002=0";
        internal const string LookTreeOrphans = "table|HK-TREE-0001=0 HK-TREE-0002=0";
        internal const string LookTreeChildren = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeDescendants = "table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeAncestors = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreePath = "table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeDepth = "table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeIsLeaf = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeLeaves = "table|HK-TREE-0001=0 HK-TREE-0002=0";
        internal const string LookTreeSubtreeSize = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
        internal const string LookTreeIsDescendant = "table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
        internal const string LookTreeLowestCommonAncestor = "table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
        internal const string LookTreeWouldCycle = "table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
        internal const string LookTreeDfsOrder = "table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
        internal const string LookTreeRollup = "table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
    }
}
