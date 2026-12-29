<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\Encoding\Cp932;
use MileageTechno\HikariKit\Fixed\ErrorCodes as FixedErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Fixed\ErrorCodes as LookCodes;

/** 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。 */
final class Pad
{
    private function __construct()
    {
    }

    private static function fillWidth(string $fill): int
    {
        $cps = U8::cps($fill);
        if (count($cps) !== 1) {
            throw Err::invalid(null, '埋め文字は 1 文字です', FixedErrorCodes::BAD_FILL_LENGTH);
        }
        $w = Cp932::charWidth($cps[0]);
        if ($w === null) {
            throw Err::invalid(null, '埋め文字が CP932 に無い文字です', FixedErrorCodes::FILL_NOT_IN_CP932);
        }
        return $w;
    }

    private static function pad(string $s, int $width, string $fill, int $overflow, int $other, bool $left): string
    {
        Util::otherOk($other);
        Util::widthArg($width);
        if ($overflow !== 0 && $overflow !== 1) {
            throw Err::invalid(null, 'あふれたときの扱いが不正です', ComErrorCodes::BAD_ENUM);
        }
        $fw = self::fillWidth($fill);
        $cps = U8::cps($s);
        $n = Util::byteLength($cps, $other);
        if ($n > $width) {
            if ($overflow === 0) {
                throw Err::range('幅を超えています', FixedErrorCodes::VALUE_TOO_LONG);
            }
            $cps = Util::truncate($cps, $width, $other);
            $n = Util::byteLength($cps, $other);
            $s = U8::fromCps($cps);
        }
        $rem = $width - $n;
        $pad = str_repeat($fill, intdiv($rem, $fw));
        if ($rem % $fw !== 0) {
            $pad .= ' ';          // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
        }
        return $left ? $pad . $s : $s . $pad;
    }

    /** 左に寄せて右を fill で埋める（幅は CP932 のバイト）。 */
    public static function ljust(string $s, int $width, string $fill, int $overflow, int $other): string
    {
        try {
            return self::pad($s, $width, $fill, $overflow, $other, false);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAD_LJUST, [$s, $width, $fill, $overflow, $other]);
        }
    }

    /** 右に寄せて左を fill で埋める。 */
    public static function rjust(string $s, int $width, string $fill, int $overflow, int $other): string
    {
        try {
            return self::pad($s, $width, $fill, $overflow, $other, true);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAD_RJUST, [$s, $width, $fill, $overflow, $other]);
        }
    }

    /** 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。 */
    public static function zeroPad(int $n, int $width, int $sign): string
    {
        try {
            Util::widthArg($width);
            if ($sign !== 0 && $sign !== 1) {
                throw Err::invalid(null, '符号の扱いが不正です', ComErrorCodes::BAD_ENUM);
            }
            if ($width < 1) {
                throw Err::invalid(null, '幅は 1 以上です', FixedErrorCodes::BAD_WIDTH);
            }
            if ($n < 0) {
                if ($sign === 0) {
                    throw Err::invalid(null, '負の数です', FixedErrorCodes::NEGATIVE_NOT_ALLOWED);
                }
                $d = (string) -$n;
                if (strlen($d) + 1 > $width) {
                    throw Err::range('桁があふれます', FixedErrorCodes::DIGITS_OVERFLOW);
                }
                return '-' . str_repeat('0', $width - 1 - strlen($d)) . $d;
            }
            $d = (string) $n;
            if (strlen($d) > $width) {
                throw Err::range('桁があふれます', FixedErrorCodes::DIGITS_OVERFLOW);
            }
            return str_repeat('0', $width - strlen($d)) . $d;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PAD_ZERO_PAD, [$n, $width, $sign]);
        }
    }
}
