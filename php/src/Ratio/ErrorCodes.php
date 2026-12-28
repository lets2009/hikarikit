<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ratio;

/** 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 負の値は使えません */
    public const NEGATIVE_VALUE = 'HK-RATIO-0001';

    /** 2 つの一覧の件数が違います */
    public const COUNT_MISMATCH = 'HK-RATIO-0002';

    /** 表の行の列が足りません */
    public const ROW_TOO_SHORT = 'HK-RATIO-0003';

    /** 期の書き方が正しくありません */
    public const BAD_PERIOD_TEXT = 'HK-RATIO-0004';

    /** 期の月が 1〜12 の外です */
    public const BAD_PERIOD_MONTH = 'HK-RATIO-0005';

    /** 期の書き方がそろっていません */
    public const PERIOD_STYLE_MIXED = 'HK-RATIO-0006';

    /** 同じ期が 2 回あります */
    public const DUPLICATE_PERIOD = 'HK-RATIO-0007';

    /** 遡る期数が 1〜1200 の外です */
    public const BAD_LAG = 'HK-RATIO-0008';

    /** 移動平均の窓が 1〜100000 の外です */
    public const BAD_WINDOW = 'HK-RATIO-0009';

    /** 基準の位置が正しくありません */
    public const BAD_BASE_POSITION = 'HK-RATIO-0010';

    /** 0000 年は扱えません */
    public const YEAR_ZERO = 'HK-RATIO-0011';
}
