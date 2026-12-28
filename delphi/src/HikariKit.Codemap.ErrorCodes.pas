{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Codemap.ErrorCodes;

interface

const
  // default が指定されていません
  CODEMAP_E_MISSING_DEFAULT = 'HK-CMAP-0001';

  // 変換表の行が 2 列ありません
  CODEMAP_E_SHORT_MAP_ROW = 'HK-CMAP-0002';

  // 変換表にないコードです
  CODEMAP_E_CODE_NOT_FOUND = 'HK-CMAP-0003';

  // 同じコードに別のコードが対応しています
  CODEMAP_E_CONFLICTING_MAPPING = 'HK-CMAP-0004';

  // 空のコードがあります
  CODEMAP_E_BLANK_CODE_IN_MAP = 'HK-CMAP-0005';

  // つなぐ相手がありません
  CODEMAP_E_UNMATCHED_MIDDLE = 'HK-CMAP-0006';

  // コードの一覧が多すぎます
  CODEMAP_E_LIST_TOO_LONG = 'HK-CMAP-0007';

implementation

end.
