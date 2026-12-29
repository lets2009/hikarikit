<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalendar;

/** 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 定義の項目の名前が不正です */
    public const UNKNOWN_OR_DUPLICATE_NAME = 'HK-CAL-0001';

    /** 定義の項目に「=」がありません */
    public const MISSING_EQUALS = 'HK-CAL-0002';

    /** base か holiday の値が不正です */
    public const BAD_BASE_OR_HOLIDAY = 'HK-CAL-0003';

    /** 毎週・第何曜日の指定が不正です */
    public const BAD_WEEKLY_OR_NTH = 'HK-CAL-0004';

    /** 毎年の休みの日付が不正です */
    public const BAD_YEARLY_ITEM = 'HK-CAL-0005';

    /** dates・work の日付の指定が不正です */
    public const BAD_DATE_ITEM = 'HK-CAL-0006';

    /** 営業時間の指定が不正です */
    public const BAD_HOURS = 'HK-CAL-0007';

    /** 日時が YYYY-MM-DD HH:MM の形ではありません */
    public const BAD_DATETIME = 'HK-CAL-0008';

    /** 分に負の数は渡せません */
    public const NEGATIVE_MINUTES = 'HK-CAL-0009';

    /** 3,700 日探しても営業日がありません */
    public const NO_BUSINESS_DAY_IN_LIMIT = 'HK-CAL-0010';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_CALENDAR_NORMALIZE = 'calendar|HK-CAL-0001=0 HK-CAL-0004=0';

    /** @internal */
    public const LOOK_CALENDAR_IS_BUSINESS_DAY = 'date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0';

    /** @internal */
    public const LOOK_CALENDAR_CLOSED_REASON = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0';

    /** @internal */
    public const LOOK_CALENDAR_NEXT_BUSINESS_DAY = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';

    /** @internal */
    public const LOOK_CALENDAR_PREV_BUSINESS_DAY = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';

    /** @internal */
    public const LOOK_CALENDAR_ADD_BUSINESS_DAYS = 'date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0';

    /** @internal */
    public const LOOK_CALENDAR_ADJUST = 'date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0';

    /** @internal */
    public const LOOK_CALENDAR_COUNT_BUSINESS_DAYS = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1';

    /** @internal */
    public const LOOK_CALENDAR_LIST_BUSINESS_DAYS = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';

    /** @internal */
    public const LOOK_CALENDAR_LIST_CLOSED_DAYS = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';

    /** @internal */
    public const LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH = 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';

    /** @internal */
    public const LOOK_CALENDAR_NTH_BUSINESS_DAY = 'year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2';

    /** @internal */
    public const LOOK_CALENDAR_LAST_BUSINESS_DAY = 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';

    /** @internal */
    public const LOOK_CALENDAR_ADD_BUSINESS_MINUTES = 'datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1';

    /** @internal */
    public const LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN = 'from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1';

    /** @internal */
    public const LOOK_HOLIDAYS_LIST_YEAR = 'year=|HK-DATE-0001=0';

    /** @internal */
    public const LOOK_HOLIDAYS_LIST_RANGE = 'from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1';

    /** @internal */
    public const LOOK_HOLIDAYS_NEXT_HOLIDAY = 'date|HK-COM-0002=0 HK-DATE-0001=0';
}
