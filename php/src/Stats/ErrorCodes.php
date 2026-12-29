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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_BASIC_COUNT = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_SUM = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_MIN = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_MAX = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_RANGE = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_MEAN = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';

    /** @internal */
    public const LOOK_BASIC_MEDIAN = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';

    /** @internal */
    public const LOOK_BASIC_MODE = 'values,tie=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1';

    /** @internal */
    public const LOOK_BASIC_MODES = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';

    /** @internal */
    public const LOOK_BASIC_QUANTILE = 'values,p,method=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0001=1';

    /** @internal */
    public const LOOK_BASIC_IQR = 'values,method=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';

    /** @internal */
    public const LOOK_BASIC_VARIANCE = 'values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';

    /** @internal */
    public const LOOK_BASIC_STDDEV = 'values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';

    /** @internal */
    public const LOOK_BASIC_COVARIANCE = 'xs,ys,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0002=0.1';

    /** @internal */
    public const LOOK_BASIC_WEIGHTED_MEAN = 'values,weights,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3 HK-STATS-0002=0.1 HK-STATS-0003=1';

    /** @internal */
    public const LOOK_BASIC_SQRT = 'value,digits=,mode=|HK-BIZ-0004=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';

    /** @internal */
    public const LOOK_BASIC_ROUND = 'value,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
}
