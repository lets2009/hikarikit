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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_MAP_NORMALIZE_KEY = 'code,fold=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_MAP_APPLY = 'code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2';

    /** @internal */
    public const LOOK_MAP_APPLY_ALL = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1';

    /** @internal */
    public const LOOK_MAP_APPLY_COLUMN = 'table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1';

    /** @internal */
    public const LOOK_MAP_CHECK = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';

    /** @internal */
    public const LOOK_MAP_FIND_CYCLES = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';

    /** @internal */
    public const LOOK_MAP_MANY_TO_ONE = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';

    /** @internal */
    public const LOOK_MAP_ONE_TO_MANY = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';

    /** @internal */
    public const LOOK_MAP_INVERT = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0';

    /** @internal */
    public const LOOK_MAP_UNMAPPED = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1';

    /** @internal */
    public const LOOK_MAP_UNUSED = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1';

    /** @internal */
    public const LOOK_MAP_COMPOSE = 'a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0';
}
