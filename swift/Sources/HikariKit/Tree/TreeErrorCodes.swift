// 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層（ツリー）のエラー番号
public enum TreeErrorCodes {
    /// 行の形が不正です
    public static let badRow = "HK-TREE-0001"

    /// id の重複か循環があります
    public static let dupOrCycle = "HK-TREE-0002"

    /// 表に無い id です
    public static let unknownId = "HK-TREE-0003"

    /// 番号が長すぎます
    public static let outlineTooLong = "HK-TREE-0004"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_TREE_CHECK = "table|HK-TREE-0001=0"
    static let LOOK_TREE_HAS_CYCLE = "table|HK-TREE-0001=0"
    static let LOOK_TREE_CYCLE_MEMBERS = "table|HK-TREE-0001=0"
    static let LOOK_TREE_ROOTS = "table|HK-TREE-0001=0 HK-TREE-0002=0"
    static let LOOK_TREE_ORPHANS = "table|HK-TREE-0001=0 HK-TREE-0002=0"
    static let LOOK_TREE_CHILDREN = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_DESCENDANTS = "table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_ANCESTORS = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_PATH = "table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_DEPTH = "table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_IS_LEAF = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_LEAVES = "table|HK-TREE-0001=0 HK-TREE-0002=0"
    static let LOOK_TREE_SUBTREE_SIZE = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
    static let LOOK_TREE_IS_DESCENDANT = "table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
    static let LOOK_TREE_LOWEST_COMMON_ANCESTOR = "table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
    static let LOOK_TREE_WOULD_CYCLE = "table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
    static let LOOK_TREE_DFS_ORDER = "table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"
    static let LOOK_TREE_ROLLUP = "table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"
}
