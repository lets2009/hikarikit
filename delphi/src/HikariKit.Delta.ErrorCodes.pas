{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Delta.ErrorCodes;

interface

const
  // 比べる列がキーの列と重なっています
  DELTA_E_COLS_OVERLAP_KEY = 'HK-DELTA-0001';

  // 同じキーの行があります
  DELTA_E_DUPLICATE_KEY = 'HK-DELTA-0002';

implementation

end.
