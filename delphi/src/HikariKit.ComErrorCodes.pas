{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.ComErrorCodes;

interface

const
  // 区分の番号が表にありません
  COM_E_BAD_ENUM = 'HK-COM-0001';

  // 存在しない日付です
  COM_E_NO_SUCH_DATE = 'HK-COM-0002';

  // 64 ビットの最小値は使えません
  COM_E_INT64_MIN = 'HK-COM-0005';

implementation

end.
