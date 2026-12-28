package HikariKit::Tree::ErrorCodes;
# 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 行の形が不正です
use constant BAD_ROW => 'HK-TREE-0001';

# id の重複か循環があります
use constant DUP_OR_CYCLE => 'HK-TREE-0002';

# 表に無い id です
use constant UNKNOWN_ID => 'HK-TREE-0003';

# 番号が長すぎます
use constant OUTLINE_TOO_LONG => 'HK-TREE-0004';

1;
