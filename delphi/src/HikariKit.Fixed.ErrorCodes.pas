{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Fixed.ErrorCodes;

interface

const
  // CP932 に無い文字があります
  FIXED_E_CHAR_NOT_IN_CP932 = 'HK-FIXED-0001';

  // 幅が小さすぎます
  FIXED_E_BAD_WIDTH = 'HK-FIXED-0002';

  // 幅が大きすぎます
  FIXED_E_WIDTH_TOO_LARGE = 'HK-FIXED-0003';

  // 埋め文字が 1 文字ではありません
  FIXED_E_BAD_FILL_LENGTH = 'HK-FIXED-0004';

  // 埋め文字が CP932 に無い文字です
  FIXED_E_FILL_NOT_IN_CP932 = 'HK-FIXED-0005';

  // 値が幅・項目の長さを超えています
  FIXED_E_VALUE_TOO_LONG = 'HK-FIXED-0006';

  // 数の桁があふれます
  FIXED_E_DIGITS_OVERFLOW = 'HK-FIXED-0007';

  // 負の数は書けません
  FIXED_E_NEGATIVE_NOT_ALLOWED = 'HK-FIXED-0008';

  // 項目の定義が空です
  FIXED_E_SPEC_EMPTY = 'HK-FIXED-0009';

  // 項目が多すぎます
  FIXED_E_TOO_MANY_FIELDS = 'HK-FIXED-0010';

  // 項目の定義が不正です
  FIXED_E_BAD_FIELD_DEFINITION = 'HK-FIXED-0011';

  // レコードが長すぎます
  FIXED_E_RECORD_TOO_LONG = 'HK-FIXED-0012';

  // CP932 として読めません
  FIXED_E_BAD_CP932_BYTES = 'HK-FIXED-0013';

  // 項目の中身が種類と合いません
  FIXED_E_FIELD_KIND_MISMATCH = 'HK-FIXED-0014';

  // 数字の項目が数字ではありません
  FIXED_E_NOT_A_NUMBER = 'HK-FIXED-0015';

  // レコードの長さが定義と違います
  FIXED_E_RECORD_LENGTH_MISMATCH = 'HK-FIXED-0016';

  // 値が項目の種類に合いません
  FIXED_E_VALUE_KIND_MISMATCH = 'HK-FIXED-0017';

  // 数字の項目の値が数字ではありません
  FIXED_E_VALUE_NOT_A_NUMBER = 'HK-FIXED-0018';

  // 項目の名前が定義と合いません
  FIXED_E_FIELD_NAME_MISMATCH = 'HK-FIXED-0019';

implementation

end.
