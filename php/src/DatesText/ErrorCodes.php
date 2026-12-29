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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_TEXT_PARSE_DATE = 'text|HK-COM-0002=0 HK-DTEXT-0001=0';

    /** @internal */
    public const LOOK_TEXT_FORMAT_DATE = 'date,pattern|HK-COM-0002=0 HK-DATE-0003=0';

    /** @internal */
    public const LOOK_TEXT_FORMAT_RANGE = 'from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1';

    /** @internal */
    public const LOOK_TEXT_PARSE_YEAR_MONTH = 'text|HK-DTEXT-0001=0';

    /** @internal */
    public const LOOK_TEXT_FORMAT_YEAR_MONTH = 'ym,style=|HK-CALC-0002=0 HK-COM-0001=1';
}
