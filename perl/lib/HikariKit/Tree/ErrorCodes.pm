package HikariKit::Tree::ErrorCodes;
# 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 行の形が不正です
use constant BAD_ROW => 'HK-TREE-0001';

# id の重複か循環があります
use constant DUP_OR_CYCLE => 'HK-TREE-0002';

# 表に無い id です
use constant UNKNOWN_ID => 'HK-TREE-0003';

# 番号が長すぎます
use constant OUTLINE_TOO_LONG => 'HK-TREE-0004';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_TREE_CHECK => 'table|HK-TREE-0001=0';
use constant LOOK_TREE_CHECK_T => 'a';
use constant LOOK_TREE_HAS_CYCLE => 'table|HK-TREE-0001=0';
use constant LOOK_TREE_HAS_CYCLE_T => 'a';
use constant LOOK_TREE_CYCLE_MEMBERS => 'table|HK-TREE-0001=0';
use constant LOOK_TREE_CYCLE_MEMBERS_T => 'a';
use constant LOOK_TREE_ROOTS => 'table|HK-TREE-0001=0 HK-TREE-0002=0';
use constant LOOK_TREE_ROOTS_T => 'a';
use constant LOOK_TREE_ORPHANS => 'table|HK-TREE-0001=0 HK-TREE-0002=0';
use constant LOOK_TREE_ORPHANS_T => 'a';
use constant LOOK_TREE_CHILDREN => 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_CHILDREN_T => 'as';
use constant LOOK_TREE_DESCENDANTS => 'table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_DESCENDANTS_T => 'asb';
use constant LOOK_TREE_ANCESTORS => 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_ANCESTORS_T => 'as';
use constant LOOK_TREE_PATH => 'table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_PATH_T => 'ass';
use constant LOOK_TREE_DEPTH => 'table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_DEPTH_T => 'asi';
use constant LOOK_TREE_IS_LEAF => 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_IS_LEAF_T => 'as';
use constant LOOK_TREE_LEAVES => 'table|HK-TREE-0001=0 HK-TREE-0002=0';
use constant LOOK_TREE_LEAVES_T => 'a';
use constant LOOK_TREE_SUBTREE_SIZE => 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
use constant LOOK_TREE_SUBTREE_SIZE_T => 'as';
use constant LOOK_TREE_IS_DESCENDANT => 'table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
use constant LOOK_TREE_IS_DESCENDANT_T => 'ass';
use constant LOOK_TREE_LOWEST_COMMON_ANCESTOR => 'table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
use constant LOOK_TREE_LOWEST_COMMON_ANCESTOR_T => 'ass';
use constant LOOK_TREE_WOULD_CYCLE => 'table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
use constant LOOK_TREE_WOULD_CYCLE_T => 'ass';
use constant LOOK_TREE_DFS_ORDER => 'table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';
use constant LOOK_TREE_DFS_ORDER_T => 'ai';
use constant LOOK_TREE_ROLLUP => 'table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';
use constant LOOK_TREE_ROLLUP_T => 'ai';

1;
