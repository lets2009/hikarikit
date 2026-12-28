<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\DecimalFormat\ErrorCodes as DecimalFormatErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 10 進数の形式（decimal_format）の内部の部品。設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。
 * 値は 64 ビットの整数で、小数点の位置（V）は持たない。バイト列は生のバイト列（PHP の string）。
 *
 * @internal
 */
final class Util
{
    const MAX_DIGITS = 18;          // 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る
    const MAX_PACKED_BYTES = 16;    // パック 10 進の読み取りで受けるバイト数（31 桁＋符号）
    const MAX_ZONED_BYTES = 31;

    private function __construct()
    {
    }

    public static function checkDigits(int $digits): void
    {
        if ($digits < 1 || $digits > self::MAX_DIGITS) {
            throw Err::invalid(null, '桁数が 1〜18 の外です', DecimalFormatErrorCodes::BAD_DIGIT_COUNT);
        }
    }

    public static function checkEnum(int $v, int $n): void
    {
        if ($v < 0 || $v >= $n) {
            throw Err::invalid(null, '番号が不正です', ComErrorCodes::BAD_ENUM);
        }
    }

    /**
     * 書き込む値 → [絶対値, 負か]。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。
     *
     * @return array{0: int, 1: bool}
     */
    public static function storeMagnitude(int $value, int $digits, bool $signed, int $overflow): array
    {
        if ($overflow !== 0 && $overflow !== 1) {
            throw Err::invalid(null, 'あふれの扱いの番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        $lim = Arith::POW10[$digits];
        $neg = $value < 0;
        $a = $neg ? -$value : $value;
        if ($overflow === 0) {
            if ($a >= $lim || ($neg && !$signed)) {
                throw Err::range('桁があふれます', DecimalFormatErrorCodes::DIGITS_OVERFLOW);
            }
            return [$a, $neg];
        }
        $a %= $lim;
        if (!$signed) {
            $neg = false;
        }
        if ($a === 0) {
            $neg = false;
        }
        return [$a, $neg];
    }

    /** 数字の文字列（先頭の 0 を含んでよい）が 10^18 以上か */
    public static function tooBig(string $digits): bool
    {
        return strlen(ltrim($digits, '0')) > 18;
    }
}
