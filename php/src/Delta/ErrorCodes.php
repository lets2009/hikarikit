<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Delta;

/** 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 比べる列がキーの列と重なっています */
    public const COLS_OVERLAP_KEY = 'HK-DELTA-0001';

    /** 同じキーの行があります */
    public const DUPLICATE_KEY = 'HK-DELTA-0002';
}
