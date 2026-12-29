<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

/** 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 置き換え表の書き方が不正です */
    public const BAD_REPLACE_TABLE = 'HK-ENC-0001';

    /** 表の項目が多すぎます */
    public const TABLE_TOO_LARGE = 'HK-ENC-0002';

    /** UTF-8 として読めないバイトがあります */
    public const BAD_UTF8 = 'HK-ENC-0003';

    /** UTF-16 として読めないバイトがあります */
    public const BAD_UTF16 = 'HK-ENC-0004';

    /** 先頭に BOM がありません */
    public const NO_BOM = 'HK-ENC-0005';

    /** 変換できない文字があります */
    public const CHAR_NOT_CONVERTIBLE = 'HK-ENC-0006';

    /** 読めないバイトがあります */
    public const BAD_BYTES = 'HK-ENC-0007';

    /** 変換表の書き方が不正です */
    public const BAD_CONVERSION_TABLE = 'HK-ENC-0008';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_CONVERT_APPLY_REPLACE_TABLE = 'input,map|HK-ENC-0001=1';

    /** @internal */
    public const LOOK_UTF8_DECODE = 'data|HK-ENC-0003=0';

    /** @internal */
    public const LOOK_UTF16_ENCODE = 'input,endian=,bom=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_UTF16_DECODE = 'data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0';

    /** @internal */
    public const LOOK_CP932_ENCODE = 'input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0';

    /** @internal */
    public const LOOK_CP932_FIND_UNCONVERTIBLE = 'input,map|HK-ENC-0001=1';

    /** @internal */
    public const LOOK_CP932_DECODE = 'data,on_error=|HK-COM-0001=1 HK-ENC-0007=0';

    /** @internal */
    public const LOOK_EBCDIC_ENCODE = 'input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0';

    /** @internal */
    public const LOOK_EBCDIC_DECODE = 'data,ccsid=,on_error=|HK-COM-0001=1.2';

    /** @internal */
    public const LOOK_EBCDIC_FIND_UNCONVERTIBLE = 'input,ccsid=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_EBCDIC_IS_VALID = 'data,ccsid=|HK-COM-0001=1';

    /** @internal */
    public const LOOK_CUSTOM_CHECK_TABLE = 'table|HK-ENC-0008=0';

    /** @internal */
    public const LOOK_CUSTOM_ENCODE = 'input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1';

    /** @internal */
    public const LOOK_CUSTOM_DECODE = 'data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1';
}
