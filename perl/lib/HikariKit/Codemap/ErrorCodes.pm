package HikariKit::Codemap::ErrorCodes;
# コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# default が指定されていません
use constant MISSING_DEFAULT => 'HK-CMAP-0001';

# 変換表の行が 2 列ありません
use constant SHORT_MAP_ROW => 'HK-CMAP-0002';

# 変換表にないコードです
use constant CODE_NOT_FOUND => 'HK-CMAP-0003';

# 同じコードに別のコードが対応しています
use constant CONFLICTING_MAPPING => 'HK-CMAP-0004';

# 空のコードがあります
use constant BLANK_CODE_IN_MAP => 'HK-CMAP-0005';

# つなぐ相手がありません
use constant UNMATCHED_MIDDLE => 'HK-CMAP-0006';

# コードの一覧が多すぎます
use constant LIST_TOO_LONG => 'HK-CMAP-0007';

1;
