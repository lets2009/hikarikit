<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesText;

/** 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 日付・年月の書き方が読み取れません */
    public const UNREADABLE = 'HK-DTEXT-0001';

    /** 日付と曜日が合いません */
    public const WEEKDAY_MISMATCH = 'HK-DTEXT-0002';

    /** 表示形式の引用符が閉じていません */
    public const UNCLOSED_QUOTE = 'HK-DTEXT-0003';
}
