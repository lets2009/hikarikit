<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat;

/** 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 桁数が 1〜18 の外です */
    public const BAD_DIGIT_COUNT = 'HK-DEC-0001';

    /** 値が桁数に入りません */
    public const DIGITS_OVERFLOW = 'HK-DEC-0002';

    /** データが空です */
    public const EMPTY_DATA = 'HK-DEC-0003';

    /** 桁の部分が読めません */
    public const BAD_DIGIT_BYTE = 'HK-DEC-0004';

    /** 符号が読めません */
    public const BAD_SIGN = 'HK-DEC-0005';

    /** バイト数が多すぎます */
    public const TOO_MANY_BYTES = 'HK-DEC-0006';

    /** 18 桁を超えます */
    public const VALUE_TOO_MANY_DIGITS = 'HK-DEC-0007';

    /** バイト数が桁数と合いません */
    public const BYTE_LENGTH_MISMATCH = 'HK-DEC-0008';

    /** 値が PICTURE の桁数に収まりません */
    public const PICTURE_OVERFLOW = 'HK-DEC-0009';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_PACKED_ENCODE = 'value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';

    /** @internal */
    public const LOOK_PACKED_DECODE = 'data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0';

    /** @internal */
    public const LOOK_PACKED_IS_VALID = 'data,style=,signed=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_ZONED_ENCODE = 'value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';

    /** @internal */
    public const LOOK_ZONED_DECODE = 'data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0';

    /** @internal */
    public const LOOK_ZONED_IS_VALID = 'data,style=,signed=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_BINARY_SIZE = 'digits=,table=|HK-COM-0001=1 HK-DEC-0001=0';

    /** @internal */
    public const LOOK_BINARY_ENCODE = 'value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';

    /** @internal */
    public const LOOK_BINARY_DECODE = 'data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0';
}
