// データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 列番号の指定が不正です */
export const BAD_COLUMN_LIST = 'HK-MIG-0001';

/** 表の行が多すぎます */
export const TOO_MANY_ROWS = 'HK-MIG-0002';

/** 列番号が 1 未満です */
export const BAD_COLUMN_NUMBER = 'HK-MIG-0003';

/** 列番号が大きすぎます */
export const COLUMN_TOO_LARGE = 'HK-MIG-0004';

/** 数として読めません */
export const NUMBER_UNREADABLE = 'HK-MIG-0005';

/** 整数にできません */
export const NOT_WHOLE_NUMBER = 'HK-MIG-0006';

/** 数の桁が多すぎます */
export const NUMBER_TOO_LONG = 'HK-MIG-0007';

/** 真偽として読めません */
export const BAD_BOOL = 'HK-MIG-0008';

/** CP932 で表せない文字があります */
export const CHAR_NOT_CP932 = 'HK-MIG-0009';

/** 文字列に不正な文字が含まれています */
export const SURROGATE_CHAR = 'HK-MIG-0010';

/** 小数点以下の桁数が多すぎます */
export const SCALE_TOO_LARGE = 'HK-MIG-0011';

/** 合計が範囲の外です */
export const SUM_OUT_OF_RANGE = 'HK-MIG-0012';

/** 引数の指定が不正です */
export const BAD_ARGUMENT = 'HK-MIG-0013';

/** 指定の値が大きすぎます */
export const VALUE_TOO_LARGE = 'HK-MIG-0014';

/** DECIMAL に収まりません */
export const DECIMAL_OVERFLOW = 'HK-MIG-0015';

/** 整数の型に収まりません */
export const INT_OVERFLOW = 'HK-MIG-0016';

/** 文字列が上限の長さを超えます */
export const TEXT_TOO_LONG = 'HK-MIG-0017';

/** 変換の引数が不正です */
export const BAD_PARAM = 'HK-MIG-0018';

/** concat は表の変換だけで使えます */
export const CONCAT_NEEDS_TABLE = 'HK-MIG-0019';

/** 定義の行が多すぎます */
export const TOO_MANY_RULES = 'HK-MIG-0020';

/** 定義の表が空です */
export const EMPTY_DEFS = 'HK-MIG-0021';

/** 定義の行の形が不正です */
export const BAD_DEF_ROW = 'HK-MIG-0022';

/** 定義の元の列が不正です */
export const BAD_DEF_SOURCE = 'HK-MIG-0023';

/** 桁あふれの定義の行が不正です */
export const BAD_LIMIT_ROW = 'HK-MIG-0024';

/** セルの値が読み取れません */
export const CELL_UNREADABLE = 'HK-MIG-0025';

// エラーの文に足す引数の指定（内部用。com_error_detail の lookAt に渡す。公開しない）
export const LOOK_VALUE_PARSE_BOOL = 'text|HK-MIG-0008=0';
export const LOOK_VALUE_PARSE_NUMBER = 'text,mode=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0007=0';
export const LOOK_VALUE_SET_SCALE = 'number,scale=,mode=|HK-COM-0001=2 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1';
export const LOOK_VALUE_FIT_DECIMAL = 'number,precision=,scale=,mode=|HK-COM-0001=3 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1.2';
export const LOOK_VALUE_FIT_INT = 'number,bits=,signed=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0016=0';
export const LOOK_VALUE_LENGTH = 'text,unit=|HK-COM-0001=1 HK-MIG-0009=0';
export const LOOK_VALUE_FIT_TEXT = 'text,max=,unit=,mode=|HK-COM-0001=2.3 HK-MIG-0013=1 HK-MIG-0014=1 HK-MIG-0017=0';
export const LOOK_VALUE_PAD = 'text,width=,fill,side=|HK-MIG-0013=1.2.3 HK-MIG-0014=1';
export const LOOK_VALUE_SUBSTR = 'text,start=,length=|HK-MIG-0013=1.2 HK-MIG-0014=1.2';
export const LOOK_VALUE_SPLIT_PART = 'text,delimiter,index=|HK-MIG-0013=1.2 HK-MIG-0014=2';
export const LOOK_CONVERT_VALUE = 'text,kind,params|HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0018=1.2';
export const LOOK_CONVERT_APPLY = 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=1';
export const LOOK_CONVERT_APPLY_COLUMN = 'table,col=,kind,params,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0008=4 HK-MIG-0018=2.3';
export const LOOK_CONVERT_ERRORS = 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=0.1';
export const LOOK_CONVERT_CHECK_DEFS = 'defs,ncols=|HK-MIG-0013=1 HK-MIG-0018=0 HK-MIG-0021=0 HK-MIG-0022=0 HK-MIG-0023=0';
export const LOOK_CONVERT_FIND_OVERFLOW = 'table,limits,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0024=1';
