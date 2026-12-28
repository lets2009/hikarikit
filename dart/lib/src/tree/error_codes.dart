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
