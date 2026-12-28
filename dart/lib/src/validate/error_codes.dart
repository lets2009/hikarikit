// 入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 入力の検査のエラー番号
abstract final class ValidateErrorCodes {
  /// マスクの指定が不正です
  static const String badMask = 'HK-VALID-0001';

  /// DECIMAL の桁数の指定が不正です
  static const String badDecimalSpec = 'HK-VALID-0002';

  /// 文字の種類の指定が不正です
  static const String badCharsetClasses = 'HK-VALID-0003';

  /// 検査の種類がありません
  static const String unknownRule = 'HK-VALID-0004';

  /// 検査の引数が不正です
  static const String badRuleParam = 'HK-VALID-0005';

  /// 規則の行が多すぎます
  static const String tooManyRules = 'HK-VALID-0006';

  /// 規則の行の形が不正です
  static const String badRuleRow = 'HK-VALID-0007';

  /// キーの列の指定が不正です
  static const String badKeyColumns = 'HK-VALID-0008';

  /// キーの列の数が合いません
  static const String keyColumnCountMismatch = 'HK-VALID-0009';

  /// 誤りの一覧の番号が数字ではありません
  static const String badErrorList = 'HK-VALID-0010';

  /// 合計の突き合わせの列の指定が不正です
  static const String badSumColumn = 'HK-VALID-0011';
}
