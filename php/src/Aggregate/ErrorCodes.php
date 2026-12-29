<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

/** 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 表の行の列が足りません */
    public const ROW_TOO_SHORT = 'HK-AGG-0001';

    /** 月度の名前の付け方と締め日が合いません */
    public const BAD_NAMING_CLOSING = 'HK-AGG-0002';

    /** 年齢階級の幅が 1〜100 の外です */
    public const BAD_BAND_WIDTH = 'HK-AGG-0003';

    /** 「何歳以上」とまとめる年齢が正しくありません */
    public const BAD_OPEN_FROM = 'HK-AGG-0004';

    /** 年齢が負です */
    public const AGE_NEGATIVE = 'HK-AGG-0005';

    /** 基準日より後の生年月日があります */
    public const BIRTH_AFTER_BASE_DATE = 'HK-AGG-0006';

    /** 階級の幅が 0 以下です */
    public const BAD_CLASS_WIDTH = 'HK-AGG-0007';

    /** 集計方法が sum か count ではありません */
    public const BAD_AGG = 'HK-AGG-0008';

    /** 並び順が first か asc ではありません */
    public const BAD_ORDER = 'HK-AGG-0009';

    /** 期間が長すぎます */
    public const PERIOD_TOO_LONG = 'HK-AGG-0010';

    /** 年齢が 200 を超えています */
    public const AGE_TOO_LARGE = 'HK-AGG-0011';

    /** 階級の数が多すぎます */
    public const TOO_MANY_CLASSES = 'HK-AGG-0012';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_PERIOD_PERIOD_OF = 'date,unit=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0';

    /** @internal */
    public const LOOK_PERIOD_LIST_PERIODS = 'from,to,unit=,spec|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-BIZ-0019=3 HK-CALC-0001=0.1 HK-COM-0001=2 HK-COM-0002=0.1';

    /** @internal */
    public const LOOK_PERIOD_BY_PERIOD = 'table,unit=,spec|HK-AGG-0001=0 HK-BIZ-0005=2 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0';

    /** @internal */
    public const LOOK_AGE_AGE_BAND = 'age,width=,open_from=|HK-AGG-0003=1 HK-AGG-0004=2 HK-AGG-0005=0 HK-AGG-0011=0';

    /** @internal */
    public const LOOK_AGE_BY_AGE_BAND = 'births,asof,width=,open_from=|HK-AGG-0003=2 HK-AGG-0004=3 HK-CALC-0001=0.1 HK-COM-0002=0.1';

    /** @internal */
    public const LOOK_HISTOGRAM_BINS = 'values,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1';

    /** @internal */
    public const LOOK_HISTOGRAM_CLASS_OF = 'value,width,start,right=|HK-AGG-0007=1 HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-COM-0001=3';

    /** @internal */
    public const LOOK_CROSS_CROSSTAB = 'table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1';

    /** @internal */
    public const LOOK_GROUP_GROUP_BY = 'table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1';
}
