{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Doitsu.ErrorCodes;

interface

const
  // spec の書き方が不正です
  DOITSU_E_SPEC_SYNTAX = 'HK-DOITSU-0001';

  // spec の名前が不正です
  DOITSU_E_BAD_SPEC_NAME = 'HK-DOITSU-0002';

  // spec に fields がありません
  DOITSU_E_MISSING_FIELDS = 'HK-DOITSU-0003';

  // fields の書き方が不正です
  DOITSU_E_BAD_FIELDS = 'HK-DOITSU-0004';

  // fields が多すぎます
  DOITSU_E_TOO_MANY_FIELDS = 'HK-DOITSU-0005';

  // threshold が 1〜100 の外です
  DOITSU_E_BAD_THRESHOLD = 'HK-DOITSU-0006';

  // block の書き方が不正です
  DOITSU_E_BAD_BLOCK = 'HK-DOITSU-0007';

  // block が多すぎます
  DOITSU_E_TOO_MANY_BLOCKS = 'HK-DOITSU-0008';

  // max_pairs が 1〜10000000 の外です
  DOITSU_E_BAD_MAX_PAIRS = 'HK-DOITSU-0009';

  // 比べる組の数が上限を超えています
  DOITSU_E_TOO_MANY_PAIRS = 'HK-DOITSU-0010';

  // 列の番号が表の幅を超えています
  DOITSU_E_COLUMN_BEYOND_WIDTH = 'HK-DOITSU-0011';

  // エラーの文に足す引数の指定（内部用。LookDetail に渡す）
  LOOK_SCORE_PAIR = 'a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2';
  LOOK_CLUSTER_GROUP = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
  LOOK_CLUSTER_PAIRS = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';

implementation

end.
