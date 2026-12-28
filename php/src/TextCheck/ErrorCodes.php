<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\TextCheck;

/** 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** flags の値が範囲の外です */
    public const BAD_FLAGS = 'HK-TCHK-0001';

    /** 1 文字ではありません */
    public const NOT_ONE_CHAR = 'HK-TCHK-0002';

    /** 水準が 1・2 以外です */
    public const BAD_LEVEL = 'HK-TCHK-0003';

    /** 郵便番号の形ではありません */
    public const BAD_POSTAL_FORMAT = 'HK-TCHK-0004';
}
