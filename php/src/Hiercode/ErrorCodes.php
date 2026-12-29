<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Hiercode;

/** 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 段の桁数の指定が不正です */
    public const BAD_WIDTHS = 'HK-HCODE-0001';

    /** 区切り文字の指定が不正です */
    public const BAD_SEP = 'HK-HCODE-0002';

    /** 使う文字の指定が不正です */
    public const BAD_CHARS = 'HK-HCODE-0003';

    /** コードが空です */
    public const CODE_EMPTY = 'HK-HCODE-0004';

    /** コードの長さが不正です */
    public const BAD_CODE_LENGTH = 'HK-HCODE-0005';

    /** 段の数が不正です */
    public const BAD_LEVEL_COUNT = 'HK-HCODE-0006';

    /** 段の書き方が不正です */
    public const BAD_SEGMENT = 'HK-HCODE-0007';

    /** 段が 0 です */
    public const ZERO_SEGMENT = 'HK-HCODE-0008';

    /** 段の数が多すぎます */
    public const TOO_MANY_LEVELS = 'HK-HCODE-0009';

    /** 段の桁数に入りません */
    public const SEGMENT_OVERFLOW = 'HK-HCODE-0010';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_CODE_VALIDATE = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1';

    /** @internal */
    public const LOOK_CODE_LEVEL = 'code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0';

    /** @internal */
    public const LOOK_CODE_SEGMENTS = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0';

    /** @internal */
    public const LOOK_CODE_JOIN = 'segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0';

    /** @internal */
    public const LOOK_CODE_PARENT = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0';

    /** @internal */
    public const LOOK_CODE_ANCESTORS = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0';

    /** @internal */
    public const LOOK_CODE_IS_ANCESTOR = 'a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1';

    /** @internal */
    public const LOOK_CODE_SORT = 'codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0';

    /** @internal */
    public const LOOK_CODE_TO_TABLE = 'codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0';

    /** @internal */
    public const LOOK_CODE_FROM_TABLE = 'table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';

    /** @internal */
    public const LOOK_CODE_NEXT_SIBLING = 'codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1';
}
