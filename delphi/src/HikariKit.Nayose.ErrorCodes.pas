{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Nayose.ErrorCodes;

interface

const
  // flags が 0〜255 の外です
  NAYOSE_E_BAD_FLAGS = 'HK-NAYOSE-0001';

implementation

end.
