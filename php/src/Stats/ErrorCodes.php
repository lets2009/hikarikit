<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Stats;

/** 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 分位の位置が正しくありません */
    public const BAD_QUANTILE_POSITION = 'HK-STATS-0001';

    /** 2 つの一覧の件数が違います */
    public const COUNT_MISMATCH = 'HK-STATS-0002';

    /** 重みが負です */
    public const NEGATIVE_WEIGHT = 'HK-STATS-0003';
}
