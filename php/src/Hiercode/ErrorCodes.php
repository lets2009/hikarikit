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
}
