package HikariKit::DatesText::ErrorCodes;
# 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 日付・年月の書き方が読み取れません
use constant UNREADABLE => 'HK-DTEXT-0001';

# 日付と曜日が合いません
use constant WEEKDAY_MISMATCH => 'HK-DTEXT-0002';

# 表示形式の引用符が閉じていません
use constant UNCLOSED_QUOTE => 'HK-DTEXT-0003';

1;
