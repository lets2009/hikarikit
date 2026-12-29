{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Migrate.ErrorCodes;

interface

const
  // 列番号の指定が不正です
  MIGRATE_E_BAD_COLUMN_LIST = 'HK-MIG-0001';

  // 表の行が多すぎます
  MIGRATE_E_TOO_MANY_ROWS = 'HK-MIG-0002';

  // 列番号が 1 未満です
  MIGRATE_E_BAD_COLUMN_NUMBER = 'HK-MIG-0003';

  // 列番号が大きすぎます
  MIGRATE_E_COLUMN_TOO_LARGE = 'HK-MIG-0004';

  // 数として読めません
  MIGRATE_E_NUMBER_UNREADABLE = 'HK-MIG-0005';

  // 整数にできません
  MIGRATE_E_NOT_WHOLE_NUMBER = 'HK-MIG-0006';

  // 数の桁が多すぎます
  MIGRATE_E_NUMBER_TOO_LONG = 'HK-MIG-0007';

  // 真偽として読めません
  MIGRATE_E_BAD_BOOL = 'HK-MIG-0008';

  // CP932 で表せない文字があります
  MIGRATE_E_CHAR_NOT_CP932 = 'HK-MIG-0009';

  // 文字列に不正な文字が含まれています
  MIGRATE_E_SURROGATE_CHAR = 'HK-MIG-0010';

  // 小数点以下の桁数が多すぎます
  MIGRATE_E_SCALE_TOO_LARGE = 'HK-MIG-0011';

  // 合計が範囲の外です
  MIGRATE_E_SUM_OUT_OF_RANGE = 'HK-MIG-0012';

  // 引数の指定が不正です
  MIGRATE_E_BAD_ARGUMENT = 'HK-MIG-0013';

  // 指定の値が大きすぎます
  MIGRATE_E_VALUE_TOO_LARGE = 'HK-MIG-0014';

  // DECIMAL に収まりません
  MIGRATE_E_DECIMAL_OVERFLOW = 'HK-MIG-0015';

  // 整数の型に収まりません
  MIGRATE_E_INT_OVERFLOW = 'HK-MIG-0016';

  // 文字列が上限の長さを超えます
  MIGRATE_E_TEXT_TOO_LONG = 'HK-MIG-0017';

  // 変換の引数が不正です
  MIGRATE_E_BAD_PARAM = 'HK-MIG-0018';

  // concat は表の変換だけで使えます
  MIGRATE_E_CONCAT_NEEDS_TABLE = 'HK-MIG-0019';

  // 定義の行が多すぎます
  MIGRATE_E_TOO_MANY_RULES = 'HK-MIG-0020';

  // 定義の表が空です
  MIGRATE_E_EMPTY_DEFS = 'HK-MIG-0021';

  // 定義の行の形が不正です
  MIGRATE_E_BAD_DEF_ROW = 'HK-MIG-0022';

  // 定義の元の列が不正です
  MIGRATE_E_BAD_DEF_SOURCE = 'HK-MIG-0023';

  // 桁あふれの定義の行が不正です
  MIGRATE_E_BAD_LIMIT_ROW = 'HK-MIG-0024';

  // セルの値が読み取れません
  MIGRATE_E_CELL_UNREADABLE = 'HK-MIG-0025';

  // エラーの文に足す引数の指定（内部用。LookDetail に渡す）
  LOOK_VALUE_PARSE_BOOL = 'text|HK-MIG-0008=0';
  LOOK_VALUE_PARSE_NUMBER = 'text,mode=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0007=0';
  LOOK_VALUE_SET_SCALE = 'number,scale=,mode=|HK-COM-0001=2 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1';
  LOOK_VALUE_FIT_DECIMAL = 'number,precision=,scale=,mode=|HK-COM-0001=3 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1.2';
  LOOK_VALUE_FIT_INT = 'number,bits=,signed=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0016=0';
  LOOK_VALUE_LENGTH = 'text,unit=|HK-COM-0001=1 HK-MIG-0009=0';
  LOOK_VALUE_FIT_TEXT = 'text,max=,unit=,mode=|HK-COM-0001=2.3 HK-MIG-0013=1 HK-MIG-0014=1 HK-MIG-0017=0';
  LOOK_VALUE_PAD = 'text,width=,fill,side=|HK-MIG-0013=1.2.3 HK-MIG-0014=1';
  LOOK_VALUE_SUBSTR = 'text,start=,length=|HK-MIG-0013=1.2 HK-MIG-0014=1.2';
  LOOK_VALUE_SPLIT_PART = 'text,delimiter,index=|HK-MIG-0013=1.2 HK-MIG-0014=2';
  LOOK_CONVERT_VALUE = 'text,kind,params|HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0018=1.2';
  LOOK_CONVERT_APPLY = 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=1';
  LOOK_CONVERT_APPLY_COLUMN = 'table,col=,kind,params,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0008=4 HK-MIG-0018=2.3';
  LOOK_CONVERT_ERRORS = 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=0.1';
  LOOK_CONVERT_CHECK_DEFS = 'defs,ncols=|HK-MIG-0013=1 HK-MIG-0018=0 HK-MIG-0021=0 HK-MIG-0022=0 HK-MIG-0023=0';
  LOOK_CONVERT_FIND_OVERFLOW = 'table,limits,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0024=1';

implementation

end.
