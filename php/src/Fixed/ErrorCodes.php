<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed;

/** 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** CP932 に無い文字があります */
    public const CHAR_NOT_IN_CP932 = 'HK-FIXED-0001';

    /** 幅が小さすぎます */
    public const BAD_WIDTH = 'HK-FIXED-0002';

    /** 幅が大きすぎます */
    public const WIDTH_TOO_LARGE = 'HK-FIXED-0003';

    /** 埋め文字が 1 文字ではありません */
    public const BAD_FILL_LENGTH = 'HK-FIXED-0004';

    /** 埋め文字が CP932 に無い文字です */
    public const FILL_NOT_IN_CP932 = 'HK-FIXED-0005';

    /** 値が幅・項目の長さを超えています */
    public const VALUE_TOO_LONG = 'HK-FIXED-0006';

    /** 数の桁があふれます */
    public const DIGITS_OVERFLOW = 'HK-FIXED-0007';

    /** 負の数は書けません */
    public const NEGATIVE_NOT_ALLOWED = 'HK-FIXED-0008';

    /** 項目の定義が空です */
    public const SPEC_EMPTY = 'HK-FIXED-0009';

    /** 項目が多すぎます */
    public const TOO_MANY_FIELDS = 'HK-FIXED-0010';

    /** 項目の定義が不正です */
    public const BAD_FIELD_DEFINITION = 'HK-FIXED-0011';

    /** レコードが長すぎます */
    public const RECORD_TOO_LONG = 'HK-FIXED-0012';

    /** CP932 として読めません */
    public const BAD_CP932_BYTES = 'HK-FIXED-0013';

    /** 項目の中身が種類と合いません */
    public const FIELD_KIND_MISMATCH = 'HK-FIXED-0014';

    /** 数字の項目が数字ではありません */
    public const NOT_A_NUMBER = 'HK-FIXED-0015';

    /** レコードの長さが定義と違います */
    public const RECORD_LENGTH_MISMATCH = 'HK-FIXED-0016';

    /** 値が項目の種類に合いません */
    public const VALUE_KIND_MISMATCH = 'HK-FIXED-0017';

    /** 数字の項目の値が数字ではありません */
    public const VALUE_NOT_A_NUMBER = 'HK-FIXED-0018';

    /** 項目の名前が定義と合いません */
    public const FIELD_NAME_MISMATCH = 'HK-FIXED-0019';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_WIDTH_BYTE_LENGTH = 'input,other=|HK-COM-0001=1 HK-FIXED-0001=0';

    /** @internal */
    public const LOOK_WIDTH_FITS = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1';

    /** @internal */
    public const LOOK_WIDTH_TRUNCATE = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1';

    /** @internal */
    public const LOOK_PAD_LJUST = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2';

    /** @internal */
    public const LOOK_PAD_RJUST = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2';

    /** @internal */
    public const LOOK_PAD_ZERO_PAD = 'n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0';

    /** @internal */
    public const LOOK_RECORD_RECORD_LENGTH = 'spec|HK-FIXED-0009=0 HK-FIXED-0011=0';

    /** @internal */
    public const LOOK_RECORD_SPLIT = 'line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0';

    /** @internal */
    public const LOOK_RECORD_SPLIT_HEX = 'data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0';

    /** @internal */
    public const LOOK_RECORD_JOIN_HEX = 'spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1';

    /** @internal */
    public const LOOK_RECORD_JOIN = 'spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1';
}
