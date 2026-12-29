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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class ReportErrorLook {
  static const String breakInsertTotals = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1';
  static const String breakBreakLevels = 'table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1';
  static const String breakRunningTotal = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1';
  static const String pageBreaks = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';
  static const String pageNumbers = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';
  static const String pageCarry = 'amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1';
  static const String formatBlankRepeats = 'table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0';
  static const String formatDisplayWidth = 'text|HK-REPORT-0016=0';
  static const String formatFit = 'text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1';
  static const String formatAmount = 'value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1';
}
