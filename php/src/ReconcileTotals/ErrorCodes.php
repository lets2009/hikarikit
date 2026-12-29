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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_TOTAL_COLUMN_HASH = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0';

    /** @internal */
    public const LOOK_TOTAL_COLUMN_HASH_ORDERED = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0';

    /** @internal */
    public const LOOK_TOTAL_ROW_HASH = 'cells,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1';

    /** @internal */
    public const LOOK_TOTAL_TABLE_HASH = 'table,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1';

    /** @internal */
    public const LOOK_TOTAL_TABLE_HASH_ORDERED = 'table,options|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-MIG-0001=1 HK-MIG-0007=0 HK-MIG-0025=0';

    /** @internal */
    public const LOOK_TOTAL_COLUMN_SUM = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0.2';

    /** @internal */
    public const LOOK_TOTAL_GROUP_TOTALS = 'table,key=,value,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-MIG-0003=1.2 HK-MIG-0004=1.2 HK-MIG-0007=0 HK-MIG-0025=0';

    /** @internal */
    public const LOOK_TOTAL_CONTROL_TOTALS = 'table,spec,options|HK-BIZ-0005=2 HK-BIZ-0017=1.2 HK-BIZ-0018=1.2 HK-MIG-0025=0.2 HK-RECON-0002=1';

    /** @internal */
    public const LOOK_TOTAL_COMPARE_TOTALS = 'before,after|HK-RECON-0004=0.1';

    /** @internal */
    public const LOOK_TOTAL_UNMATCHED_ROWS = 'before,after,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2';

    /** @internal */
    public const LOOK_TOTAL_BLOCK_HASHES = 'table,size=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0001=2 HK-RECON-0005=1 HK-RECON-0006=1';
}
