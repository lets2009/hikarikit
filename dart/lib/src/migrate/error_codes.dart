// データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// データ移行の変換のエラー番号
abstract final class MigrateErrorCodes {
  /// 列番号の指定が不正です
  static const String badColumnList = 'HK-MIG-0001';

  /// 表の行が多すぎます
  static const String tooManyRows = 'HK-MIG-0002';

  /// 列番号が 1 未満です
  static const String badColumnNumber = 'HK-MIG-0003';

  /// 列番号が大きすぎます
  static const String columnTooLarge = 'HK-MIG-0004';

  /// 数として読めません
  static const String numberUnreadable = 'HK-MIG-0005';

  /// 整数にできません
  static const String notWholeNumber = 'HK-MIG-0006';

  /// 数の桁が多すぎます
  static const String numberTooLong = 'HK-MIG-0007';

  /// 真偽として読めません
  static const String badBool = 'HK-MIG-0008';

  /// CP932 で表せない文字があります
  static const String charNotCp932 = 'HK-MIG-0009';

  /// 文字列に不正な文字が含まれています
  static const String surrogateChar = 'HK-MIG-0010';

  /// 小数点以下の桁数が多すぎます
  static const String scaleTooLarge = 'HK-MIG-0011';

  /// 合計が範囲の外です
  static const String sumOutOfRange = 'HK-MIG-0012';

  /// 引数の指定が不正です
  static const String badArgument = 'HK-MIG-0013';

  /// 指定の値が大きすぎます
  static const String valueTooLarge = 'HK-MIG-0014';

  /// DECIMAL に収まりません
  static const String decimalOverflow = 'HK-MIG-0015';

  /// 整数の型に収まりません
  static const String intOverflow = 'HK-MIG-0016';

  /// 文字列が上限の長さを超えます
  static const String textTooLong = 'HK-MIG-0017';

  /// 変換の引数が不正です
  static const String badParam = 'HK-MIG-0018';

  /// concat は表の変換だけで使えます
  static const String concatNeedsTable = 'HK-MIG-0019';

  /// 定義の行が多すぎます
  static const String tooManyRules = 'HK-MIG-0020';

  /// 定義の表が空です
  static const String emptyDefs = 'HK-MIG-0021';

  /// 定義の行の形が不正です
  static const String badDefRow = 'HK-MIG-0022';

  /// 定義の元の列が不正です
  static const String badDefSource = 'HK-MIG-0023';

  /// 桁あふれの定義の行が不正です
  static const String badLimitRow = 'HK-MIG-0024';

  /// セルの値が読み取れません
  static const String cellUnreadable = 'HK-MIG-0025';
}
