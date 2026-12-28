<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

/** 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 文字列が長すぎます */
    public const TEXT_TOO_LONG = 'HK-NTEXT-0001';

    /** 「¥」と「円」が両方あります */
    public const CURRENCY_MARK_CONFLICT = 'HK-NTEXT-0002';

    /** 符号が 2 つ以上あります */
    public const TOO_MANY_SIGNS = 'HK-NTEXT-0003';

    /** 数字として読めません */
    public const NOT_A_NUMBER = 'HK-NTEXT-0004';

    /** 単位の順序が不正です */
    public const BAD_UNIT_ORDER = 'HK-NTEXT-0005';

    /** 桁数が多すぎます */
    public const TOO_MANY_DIGITS = 'HK-NTEXT-0006';

    /** 値が扱える範囲の外です */
    public const VALUE_OUT_OF_RANGE = 'HK-NTEXT-0007';

    /** 小数点以下の桁数が 0〜18 の外です */
    public const SCALE_OUT_OF_RANGE = 'HK-NTEXT-0008';
}
