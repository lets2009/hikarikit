// 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 名寄せのエラー番号
abstract final class NayoseErrorCodes {
  /// flags が 0〜255 の外です
  static const String badFlags = 'HK-NAYOSE-0001';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class NayoseErrorLook {
  static const String nayoseNormalizeText = 'input,flags=|HK-NAYOSE-0001=1';
  static const String nayoseNormalizeCompany = 'input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1';
  static const String nayoseNormalizePerson = 'input,flags=|HK-NAYOSE-0001=1';
  static const String nayoseNormalizeKana = 'input,flags=|HK-NAYOSE-0001=1';
  static const String nayoseNormalizeAddress = 'input,flags=|HK-NAYOSE-0001=1';
}
