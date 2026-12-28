<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Codemap;

/** コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** default が指定されていません */
    public const MISSING_DEFAULT = 'HK-CMAP-0001';

    /** 変換表の行が 2 列ありません */
    public const SHORT_MAP_ROW = 'HK-CMAP-0002';

    /** 変換表にないコードです */
    public const CODE_NOT_FOUND = 'HK-CMAP-0003';

    /** 同じコードに別のコードが対応しています */
    public const CONFLICTING_MAPPING = 'HK-CMAP-0004';

    /** 空のコードがあります */
    public const BLANK_CODE_IN_MAP = 'HK-CMAP-0005';

    /** つなぐ相手がありません */
    public const UNMATCHED_MIDDLE = 'HK-CMAP-0006';

    /** コードの一覧が多すぎます */
    public const LIST_TOO_LONG = 'HK-CMAP-0007';
}
