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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class ValidateErrorLook {
  static const String valueIsDecimal = 'text,precision=,scale=|HK-VALID-0002=1.2';
  static const String valueIsDate = 'text,mode=|HK-COM-0001=1';
  static const String valueIsTime = 'text,mode=|HK-COM-0001=1';
  static const String valueIsPostal = 'text,mode=|HK-COM-0001=1';
  static const String valueIsEmail = 'text,mode=|HK-COM-0001=1';
  static const String valueIsCharset = 'text,classes=|HK-VALID-0003=1';
  static const String valueMatchesMask = 'text,mask|HK-VALID-0001=1';
  static const String valueCompareDecimal = 'a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1';
  static const String ruleCheckValue = 'text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2';
  static const String ruleCheckRules = 'rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0';
  static const String tableCheck = 'table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1';
  static const String tableSummary = 'errors|HK-VALID-0010=0';
  static const String tableFindDuplicates = 'table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1';
  static const String tableCheckRef = 'table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3';
  static const String tableCheckRows = 'table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1';
  static const String tableCheckSum = 'detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2';
}
