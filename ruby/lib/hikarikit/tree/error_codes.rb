# frozen_string_literal: true

module HikariKit
  module Tree
    # 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 行の形が不正です
      BAD_ROW = 'HK-TREE-0001'

      # id の重複か循環があります
      DUP_OR_CYCLE = 'HK-TREE-0002'

      # 表に無い id です
      UNKNOWN_ID = 'HK-TREE-0003'

      # 番号が長すぎます
      OUTLINE_TOO_LONG = 'HK-TREE-0004'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_TREE_CHECK = 'table|HK-TREE-0001=0'
      LOOK_TREE_HAS_CYCLE = 'table|HK-TREE-0001=0'
      LOOK_TREE_CYCLE_MEMBERS = 'table|HK-TREE-0001=0'
      LOOK_TREE_ROOTS = 'table|HK-TREE-0001=0 HK-TREE-0002=0'
      LOOK_TREE_ORPHANS = 'table|HK-TREE-0001=0 HK-TREE-0002=0'
      LOOK_TREE_CHILDREN = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_DESCENDANTS = 'table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_ANCESTORS = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_PATH = 'table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_DEPTH = 'table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_IS_LEAF = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_LEAVES = 'table|HK-TREE-0001=0 HK-TREE-0002=0'
      LOOK_TREE_SUBTREE_SIZE = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1'
      LOOK_TREE_IS_DESCENDANT = 'table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2'
      LOOK_TREE_LOWEST_COMMON_ANCESTOR = 'table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2'
      LOOK_TREE_WOULD_CYCLE = 'table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2'
      LOOK_TREE_DFS_ORDER = 'table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0'
      LOOK_TREE_ROLLUP = 'table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0'
      private_constant(
        :LOOK_TREE_CHECK,
        :LOOK_TREE_HAS_CYCLE,
        :LOOK_TREE_CYCLE_MEMBERS,
        :LOOK_TREE_ROOTS,
        :LOOK_TREE_ORPHANS,
        :LOOK_TREE_CHILDREN,
        :LOOK_TREE_DESCENDANTS,
        :LOOK_TREE_ANCESTORS,
        :LOOK_TREE_PATH,
        :LOOK_TREE_DEPTH,
        :LOOK_TREE_IS_LEAF,
        :LOOK_TREE_LEAVES,
        :LOOK_TREE_SUBTREE_SIZE,
        :LOOK_TREE_IS_DESCENDANT,
        :LOOK_TREE_LOWEST_COMMON_ANCESTOR,
        :LOOK_TREE_WOULD_CYCLE,
        :LOOK_TREE_DFS_ORDER,
        :LOOK_TREE_ROLLUP
      )
    end
  end
end
