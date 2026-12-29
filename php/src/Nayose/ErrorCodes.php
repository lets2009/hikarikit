<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose;

/** 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** flags が 0〜255 の外です */
    public const BAD_FLAGS = 'HK-NAYOSE-0001';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_NAYOSE_NORMALIZE_TEXT = 'input,flags=|HK-NAYOSE-0001=1';

    /** @internal */
    public const LOOK_NAYOSE_NORMALIZE_COMPANY = 'input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1';

    /** @internal */
    public const LOOK_NAYOSE_NORMALIZE_PERSON = 'input,flags=|HK-NAYOSE-0001=1';

    /** @internal */
    public const LOOK_NAYOSE_NORMALIZE_KANA = 'input,flags=|HK-NAYOSE-0001=1';

    /** @internal */
    public const LOOK_NAYOSE_NORMALIZE_ADDRESS = 'input,flags=|HK-NAYOSE-0001=1';
}
