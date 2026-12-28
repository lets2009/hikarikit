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

1;
