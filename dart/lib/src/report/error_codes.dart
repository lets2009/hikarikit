// 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 帳票の組み立てのエラー番号
abstract final class ReportErrorCodes {
  /// 列番号の指定が不正です
  static const String badColumnList = 'HK-REPORT-0001';

  /// 行の列数がそろっていません
  static const String raggedRows = 'HK-REPORT-0002';

  /// 列がありません
  static const String noColumns = 'HK-REPORT-0003';

  /// 列番号が列数を超えています
  static const String columnOutOfTable = 'HK-REPORT-0004';

  /// キーが多すぎます
  static const String tooManyKeys = 'HK-REPORT-0005';

  /// 見出しの列の指定が不正です
  static const String badLabelColumn = 'HK-REPORT-0006';

  /// キーの列は合計できません
  static const String sumKeyOverlap = 'HK-REPORT-0007';

  /// 合計の列は 1 つです
  static const String badSumCount = 'HK-REPORT-0008';

  /// キーの数より大きい段の見出しです
  static const String badLevelLabel = 'HK-REPORT-0009';

  /// 行の種類が不正です
  static const String badRowKind = 'HK-REPORT-0010';

  /// 見出しの行数が多すぎます
  static const String headTooLarge = 'HK-REPORT-0011';

  /// 1 ページの行数が 1 未満です
  static const String perPageTooSmall = 'HK-REPORT-0012';

  /// 1 ページの行数が多すぎます
  static const String perPageTooLarge = 'HK-REPORT-0013';

  /// 件数が違います
  static const String countMismatch = 'HK-REPORT-0014';

  /// ページ番号の並びが不正です
  static const String badPageNumbers = 'HK-REPORT-0015';

  /// 制御文字は幅を決められません
  static const String controlChar = 'HK-REPORT-0016';

  /// 幅の指定が範囲の外です
  static const String badWidth = 'HK-REPORT-0017';

  /// 幅に入りません
  static const String textTooWide = 'HK-REPORT-0018';
}
