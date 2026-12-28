<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\ReconcileTotals;

/** 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 空のセルがあります */
    public const BLANK_NUMBER = 'HK-RECON-0001';

    /** コントロールトータルの指定が不正です */
    public const BAD_CONTROL_SPEC = 'HK-RECON-0002';

    /** 行の列数が多すぎます */
    public const ROW_TOO_WIDE = 'HK-RECON-0003';

    /** コントロールトータルの列が数字ではありません */
    public const BAD_TOTAL_COLUMN = 'HK-RECON-0004';

    /** 区間の行数が 1 未満です */
    public const BAD_BLOCK_SIZE = 'HK-RECON-0005';

    /** 区間の行数が多すぎます */
    public const BLOCK_SIZE_TOO_LARGE = 'HK-RECON-0006';
}
