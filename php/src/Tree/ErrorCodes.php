<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tree;

/** 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 行の形が不正です */
    public const BAD_ROW = 'HK-TREE-0001';

    /** id の重複か循環があります */
    public const DUP_OR_CYCLE = 'HK-TREE-0002';

    /** 表に無い id です */
    public const UNKNOWN_ID = 'HK-TREE-0003';

    /** 番号が長すぎます */
    public const OUTLINE_TOO_LONG = 'HK-TREE-0004';
}
