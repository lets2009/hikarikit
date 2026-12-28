{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Tree.ErrorCodes;

interface

const
  // 行の形が不正です
  TREE_E_BAD_ROW = 'HK-TREE-0001';

  // id の重複か循環があります
  TREE_E_DUP_OR_CYCLE = 'HK-TREE-0002';

  // 表に無い id です
  TREE_E_UNKNOWN_ID = 'HK-TREE-0003';

  // 番号が長すぎます
  TREE_E_OUTLINE_TOO_LONG = 'HK-TREE-0004';

implementation

end.
