package HikariKit::Migrate::ErrorCodes;
# データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 列番号の指定が不正です
use constant BAD_COLUMN_LIST => 'HK-MIG-0001';

# 表の行が多すぎます
use constant TOO_MANY_ROWS => 'HK-MIG-0002';

# 列番号が 1 未満です
use constant BAD_COLUMN_NUMBER => 'HK-MIG-0003';

# 列番号が大きすぎます
use constant COLUMN_TOO_LARGE => 'HK-MIG-0004';

# 数として読めません
use constant NUMBER_UNREADABLE => 'HK-MIG-0005';

# 整数にできません
use constant NOT_WHOLE_NUMBER => 'HK-MIG-0006';

# 数の桁が多すぎます
use constant NUMBER_TOO_LONG => 'HK-MIG-0007';

# 真偽として読めません
use constant BAD_BOOL => 'HK-MIG-0008';

# CP932 で表せない文字があります
use constant CHAR_NOT_CP932 => 'HK-MIG-0009';

# 文字列に不正な文字が含まれています
use constant SURROGATE_CHAR => 'HK-MIG-0010';

# 小数点以下の桁数が多すぎます
use constant SCALE_TOO_LARGE => 'HK-MIG-0011';

# 合計が範囲の外です
use constant SUM_OUT_OF_RANGE => 'HK-MIG-0012';

# 引数の指定が不正です
use constant BAD_ARGUMENT => 'HK-MIG-0013';

# 指定の値が大きすぎます
use constant VALUE_TOO_LARGE => 'HK-MIG-0014';

# DECIMAL に収まりません
use constant DECIMAL_OVERFLOW => 'HK-MIG-0015';

# 整数の型に収まりません
use constant INT_OVERFLOW => 'HK-MIG-0016';

# 文字列が上限の長さを超えます
use constant TEXT_TOO_LONG => 'HK-MIG-0017';

# 変換の引数が不正です
use constant BAD_PARAM => 'HK-MIG-0018';

# concat は表の変換だけで使えます
use constant CONCAT_NEEDS_TABLE => 'HK-MIG-0019';

# 定義の行が多すぎます
use constant TOO_MANY_RULES => 'HK-MIG-0020';

# 定義の表が空です
use constant EMPTY_DEFS => 'HK-MIG-0021';

# 定義の行の形が不正です
use constant BAD_DEF_ROW => 'HK-MIG-0022';

# 定義の元の列が不正です
use constant BAD_DEF_SOURCE => 'HK-MIG-0023';

# 桁あふれの定義の行が不正です
use constant BAD_LIMIT_ROW => 'HK-MIG-0024';

# セルの値が読み取れません
use constant CELL_UNREADABLE => 'HK-MIG-0025';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_VALUE_PARSE_BOOL => 'text|HK-MIG-0008=0';
use constant LOOK_VALUE_PARSE_BOOL_T => 's';
use constant LOOK_VALUE_PARSE_NUMBER => 'text,mode=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0007=0';
use constant LOOK_VALUE_PARSE_NUMBER_T => 'si';
use constant LOOK_VALUE_SET_SCALE => 'number,scale=,mode=|HK-COM-0001=2 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1';
use constant LOOK_VALUE_SET_SCALE_T => 'sii';
use constant LOOK_VALUE_FIT_DECIMAL => 'number,precision=,scale=,mode=|HK-COM-0001=3 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1.2';
use constant LOOK_VALUE_FIT_DECIMAL_T => 'siii';
use constant LOOK_VALUE_FIT_INT => 'number,bits=,signed=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0016=0';
use constant LOOK_VALUE_FIT_INT_T => 'sib';
use constant LOOK_VALUE_LENGTH => 'text,unit=|HK-COM-0001=1 HK-MIG-0009=0';
use constant LOOK_VALUE_LENGTH_T => 'si';
use constant LOOK_VALUE_FIT_TEXT => 'text,max=,unit=,mode=|HK-COM-0001=2.3 HK-MIG-0013=1 HK-MIG-0014=1 HK-MIG-0017=0';
use constant LOOK_VALUE_FIT_TEXT_T => 'siii';
use constant LOOK_VALUE_PAD => 'text,width=,fill,side=|HK-MIG-0013=1.2.3 HK-MIG-0014=1';
use constant LOOK_VALUE_PAD_T => 'sisi';
use constant LOOK_VALUE_SUBSTR => 'text,start=,length=|HK-MIG-0013=1.2 HK-MIG-0014=1.2';
use constant LOOK_VALUE_SUBSTR_T => 'sii';
use constant LOOK_VALUE_SPLIT_PART => 'text,delimiter,index=|HK-MIG-0013=1.2 HK-MIG-0014=2';
use constant LOOK_VALUE_SPLIT_PART_T => 'ssi';
use constant LOOK_CONVERT_VALUE => 'text,kind,params|HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0018=1.2';
use constant LOOK_CONVERT_VALUE_T => 'ssa';
use constant LOOK_CONVERT_APPLY => 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=1';
use constant LOOK_CONVERT_APPLY_T => 'aas';
use constant LOOK_CONVERT_APPLY_COLUMN => 'table,col=,kind,params,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0008=4 HK-MIG-0018=2.3';
use constant LOOK_CONVERT_APPLY_COLUMN_T => 'aisas';
use constant LOOK_CONVERT_ERRORS => 'table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=0.1';
use constant LOOK_CONVERT_ERRORS_T => 'aas';
use constant LOOK_CONVERT_CHECK_DEFS => 'defs,ncols=|HK-MIG-0013=1 HK-MIG-0018=0 HK-MIG-0021=0 HK-MIG-0022=0 HK-MIG-0023=0';
use constant LOOK_CONVERT_CHECK_DEFS_T => 'ai';
use constant LOOK_CONVERT_FIND_OVERFLOW => 'table,limits,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0024=1';
use constant LOOK_CONVERT_FIND_OVERFLOW_T => 'aas';

1;
