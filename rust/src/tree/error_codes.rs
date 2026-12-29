//! 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 行の形が不正です
pub const BAD_ROW: &str = "HK-TREE-0001";

/// id の重複か循環があります
pub const DUP_OR_CYCLE: &str = "HK-TREE-0002";

/// 表に無い id です
pub const UNKNOWN_ID: &str = "HK-TREE-0003";

/// 番号が長すぎます
pub const OUTLINE_TOO_LONG: &str = "HK-TREE-0004";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_TREE_CHECK: &str = "table|HK-TREE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_HAS_CYCLE: &str = "table|HK-TREE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_CYCLE_MEMBERS: &str = "table|HK-TREE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_ROOTS: &str = "table|HK-TREE-0001=0 HK-TREE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_ORPHANS: &str = "table|HK-TREE-0001=0 HK-TREE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_CHILDREN: &str = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_DESCENDANTS: &str = "table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_ANCESTORS: &str = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_PATH: &str = "table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_DEPTH: &str = "table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_IS_LEAF: &str = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_LEAVES: &str = "table|HK-TREE-0001=0 HK-TREE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_SUBTREE_SIZE: &str = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_IS_DESCENDANT: &str = "table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_LOWEST_COMMON_ANCESTOR: &str = "table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_WOULD_CYCLE: &str = "table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_DFS_ORDER: &str = "table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_TREE_ROLLUP: &str = "table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
