// 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 固定長のエラー番号
abstract final class FixedErrorCodes {
  /// CP932 に無い文字があります
  static const String charNotInCp932 = 'HK-FIXED-0001';

  /// 幅が小さすぎます
  static const String badWidth = 'HK-FIXED-0002';

  /// 幅が大きすぎます
  static const String widthTooLarge = 'HK-FIXED-0003';

  /// 埋め文字が 1 文字ではありません
  static const String badFillLength = 'HK-FIXED-0004';

  /// 埋め文字が CP932 に無い文字です
  static const String fillNotInCp932 = 'HK-FIXED-0005';

  /// 値が幅・項目の長さを超えています
  static const String valueTooLong = 'HK-FIXED-0006';

  /// 数の桁があふれます
  static const String digitsOverflow = 'HK-FIXED-0007';

  /// 負の数は書けません
  static const String negativeNotAllowed = 'HK-FIXED-0008';

  /// 項目の定義が空です
  static const String specEmpty = 'HK-FIXED-0009';

  /// 項目が多すぎます
  static const String tooManyFields = 'HK-FIXED-0010';

  /// 項目の定義が不正です
  static const String badFieldDefinition = 'HK-FIXED-0011';

  /// レコードが長すぎます
  static const String recordTooLong = 'HK-FIXED-0012';

  /// CP932 として読めません
  static const String badCp932Bytes = 'HK-FIXED-0013';

  /// 項目の中身が種類と合いません
  static const String fieldKindMismatch = 'HK-FIXED-0014';

  /// 数字の項目が数字ではありません
  static const String notANumber = 'HK-FIXED-0015';

  /// レコードの長さが定義と違います
  static const String recordLengthMismatch = 'HK-FIXED-0016';

  /// 値が項目の種類に合いません
  static const String valueKindMismatch = 'HK-FIXED-0017';

  /// 数字の項目の値が数字ではありません
  static const String valueNotANumber = 'HK-FIXED-0018';

  /// 項目の名前が定義と合いません
  static const String fieldNameMismatch = 'HK-FIXED-0019';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class FixedErrorLook {
  static const String widthByteLength = 'input,other=|HK-COM-0001=1 HK-FIXED-0001=0';
  static const String widthFits = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1';
  static const String widthTruncate = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1';
  static const String padLjust = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2';
  static const String padRjust = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2';
  static const String padZeroPad = 'n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0';
  static const String recordRecordLength = 'spec|HK-FIXED-0009=0 HK-FIXED-0011=0';
  static const String recordSplit = 'line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0';
  static const String recordSplitHex = 'data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0';
  static const String recordJoinHex = 'spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1';
  static const String recordJoin = 'spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1';
}
