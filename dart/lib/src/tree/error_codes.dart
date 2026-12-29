// 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層（ツリー）のエラー番号
abstract final class TreeErrorCodes {
  /// 行の形が不正です
  static const String badRow = 'HK-TREE-0001';

  /// id の重複か循環があります
  static const String dupOrCycle = 'HK-TREE-0002';

  /// 表に無い id です
  static const String unknownId = 'HK-TREE-0003';

  /// 番号が長すぎます
  static const String outlineTooLong = 'HK-TREE-0004';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class TreeErrorLook {
  static const String treeCheck = 'table|HK-TREE-0001=0';
  static const String treeHasCycle = 'table|HK-TREE-0001=0';
  static const String treeCycleMembers = 'table|HK-TREE-0001=0';
  static const String treeRoots = 'table|HK-TREE-0001=0 HK-TREE-0002=0';
  static const String treeOrphans = 'table|HK-TREE-0001=0 HK-TREE-0002=0';
  static const String treeChildren = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeDescendants = 'table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeAncestors = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treePath = 'table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeDepth = 'table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeIsLeaf = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeLeaves = 'table|HK-TREE-0001=0 HK-TREE-0002=0';
  static const String treeSubtreeSize = 'table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1';
  static const String treeIsDescendant = 'table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
  static const String treeLowestCommonAncestor = 'table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
  static const String treeWouldCycle = 'table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2';
  static const String treeDfsOrder = 'table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';
  static const String treeRollup = 'table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';
}
