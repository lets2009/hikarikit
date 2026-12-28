// 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字のエラー番号
abstract final class TextErrorCodes {
  /// 全銀フォーマットで使えない文字です
  static const String charNotZengin = 'HK-TEXT-0001';

  /// 同じ種類の略語が 2 回あります
  static const String duplicateAbbreviation = 'HK-TEXT-0002';
}
