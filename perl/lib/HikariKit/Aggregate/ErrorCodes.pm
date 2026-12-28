package HikariKit::Aggregate::ErrorCodes;
# 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 表の行の列が足りません
use constant ROW_TOO_SHORT => 'HK-AGG-0001';

# 月度の名前の付け方と締め日が合いません
use constant BAD_NAMING_CLOSING => 'HK-AGG-0002';

# 年齢階級の幅が 1〜100 の外です
use constant BAD_BAND_WIDTH => 'HK-AGG-0003';

# 「何歳以上」とまとめる年齢が正しくありません
use constant BAD_OPEN_FROM => 'HK-AGG-0004';

# 年齢が負です
use constant AGE_NEGATIVE => 'HK-AGG-0005';

# 基準日より後の生年月日があります
use constant BIRTH_AFTER_BASE_DATE => 'HK-AGG-0006';

# 階級の幅が 0 以下です
use constant BAD_CLASS_WIDTH => 'HK-AGG-0007';

# 集計方法が sum か count ではありません
use constant BAD_AGG => 'HK-AGG-0008';

# 並び順が first か asc ではありません
use constant BAD_ORDER => 'HK-AGG-0009';

# 期間が長すぎます
use constant PERIOD_TOO_LONG => 'HK-AGG-0010';

# 年齢が 200 を超えています
use constant AGE_TOO_LARGE => 'HK-AGG-0011';

# 階級の数が多すぎます
use constant TOO_MANY_CLASSES => 'HK-AGG-0012';

1;
