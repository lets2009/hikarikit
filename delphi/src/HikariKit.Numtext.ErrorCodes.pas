{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Numtext.ErrorCodes;

interface

const
  // 文字列が長すぎます
  NUMTEXT_E_TEXT_TOO_LONG = 'HK-NTEXT-0001';

  // 「¥」と「円」が両方あります
  NUMTEXT_E_CURRENCY_MARK_CONFLICT = 'HK-NTEXT-0002';

  // 符号が 2 つ以上あります
  NUMTEXT_E_TOO_MANY_SIGNS = 'HK-NTEXT-0003';

  // 数字として読めません
  NUMTEXT_E_NOT_A_NUMBER = 'HK-NTEXT-0004';

  // 単位の順序が不正です
  NUMTEXT_E_BAD_UNIT_ORDER = 'HK-NTEXT-0005';

  // 桁数が多すぎます
  NUMTEXT_E_TOO_MANY_DIGITS = 'HK-NTEXT-0006';

  // 値が扱える範囲の外です
  NUMTEXT_E_VALUE_OUT_OF_RANGE = 'HK-NTEXT-0007';

  // 小数点以下の桁数が 0〜18 の外です
  NUMTEXT_E_SCALE_OUT_OF_RANGE = 'HK-NTEXT-0008';

implementation

end.
