<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

/** 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** flags が 0〜255 の外です */
    public const BAD_FLAGS = 'HK-NAYOSE-0001';
}
