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
}
