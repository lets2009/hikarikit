package HikariKit::Allocate::ErrorCodes;
# 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 数量の小数点以下が 3 桁を超えています
use constant QTY_TOO_MANY_DECIMALS => 'HK-ALLOC-0001';

# 負の値は使えません
use constant NEGATIVE_VALUE => 'HK-ALLOC-0002';

# 数量が 0 以下です
use constant QTY_NOT_POSITIVE => 'HK-ALLOC-0003';

# 金額が 0 以上の整数ではありません
use constant AMOUNT_NOT_NONNEG_INTEGER => 'HK-ALLOC-0004';

# 表が空です
use constant TABLE_EMPTY => 'HK-ALLOC-0005';

# 受払の行の形が正しくありません
use constant BAD_LEDGER_ROW => 'HK-ALLOC-0006';

# 加重平均の件数・桁数が正しくありません
use constant WEIGHTED_ARGS_INVALID => 'HK-ALLOC-0007';

# 数量の合計が 0 です
use constant QTY_TOTAL_ZERO => 'HK-ALLOC-0008';

# 平均単価の桁数が 0〜6 の外です
use constant PRICE_SCALE_OUT_OF_RANGE => 'HK-ALLOC-0009';

# 払出が在庫より多いです
use constant ISSUE_MORE_THAN_STOCK => 'HK-ALLOC-0010';

# 払出数量が正しくありません
use constant ISSUE_QTY_INVALID => 'HK-ALLOC-0011';

# 値引きの率が 100 を超えています
use constant DISCOUNT_RATE_OVER_100 => 'HK-ALLOC-0012';

# 値引きの額が正しくありません
use constant DISCOUNT_AMOUNT_INVALID => 'HK-ALLOC-0013';

# 利益率（または桁数）が正しくありません
use constant MARGIN_INVALID => 'HK-ALLOC-0014';

# 値入率（または桁数）が正しくありません
use constant MARKUP_INVALID => 'HK-ALLOC-0015';

# 重みが正しくありません
use constant WEIGHTS_INVALID => 'HK-ALLOC-0016';

# 人数が 1 より小さいです
use constant PEOPLE_LESS_THAN_1 => 'HK-ALLOC-0017';

# 明細・値引きが正しくありません
use constant LINES_DISCOUNT_INVALID => 'HK-ALLOC-0018';

# 明細・税率が正しくありません
use constant LINES_TAX_INVALID => 'HK-ALLOC-0019';

# 金額が扱える範囲の外です
use constant AMOUNT_OUT_OF_RANGE => 'HK-ALLOC-0020';

# 結果が扱える範囲の外です
use constant RESULT_OUT_OF_RANGE => 'HK-ALLOC-0021';

# 在庫の数量・金額が扱える範囲の外です
use constant STOCK_OUT_OF_RANGE => 'HK-ALLOC-0022';

# 合計が扱える範囲の外です
use constant SUM_OUT_OF_RANGE => 'HK-ALLOC-0023';

# 調整した値が負になります
use constant ADJUSTED_NEGATIVE => 'HK-ALLOC-0024';

# 人数が多すぎます
use constant PEOPLE_TOO_MANY => 'HK-ALLOC-0025';

1;
