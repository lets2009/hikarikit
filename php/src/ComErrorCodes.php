<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit;

/** 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ComErrorCodes
{
    private function __construct()
    {
    }

    /** 区分の番号が表にありません */
    public const BAD_ENUM = 'HK-COM-0001';

    /** 存在しない日付です */
    public const NO_SUCH_DATE = 'HK-COM-0002';

    /** 64 ビットの最小値は使えません */
    public const INT64_MIN = 'HK-COM-0005';

    /** UTF-8 として読めない文字列です */
    public const INVALID_UTF8 = 'HK-COM-0006';
}
