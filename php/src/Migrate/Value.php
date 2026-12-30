<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Migrate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Migrate\ErrorCodes as MigrateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Migrate\ErrorCodes as LookCodes;

/**
 * 項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（仕様は 説明書_データ移行モジュール.md）。
 * Python 版 migrate/value.py の移植（関数 id migrate.value.*）。
 */
final class Value
{
    private function __construct()
    {
    }

    private static function needMode4(int $m): void
    {
        if ($m < 0 || $m > 3) {
            throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
        }
    }

    /** 空のゆれ（空・NULL・-・n/a など）かどうか調べる */
    public static function isBlank(string $t): bool
    {
        return Core::isBlank($t);
    }

    /** 真偽のゆれ（1・Y・有・○ など）を真偽にする（空なら null） */
    public static function parseBool(string $t): ?bool
    {
        try {
            return Core::parseBool($t);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_PARSE_BOOL, [$t]);
        }
    }

    /** 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする */
    public static function parseNumber(string $t, int $mode): string
    {
        try {
            if ($mode < 0 || $mode > 2) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            list($v, $s) = Core::readNumber($t, $mode);
            return Core::fmtDec($v, $s);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_PARSE_NUMBER, [$t, $mode]);
        }
    }

    /** 小数点以下の桁数をそろえる（端数処理を選ぶ） */
    public static function setScale(string $t, int $scale, int $mode): string
    {
        try {
            if ($scale < 0 || $scale > 18) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            self::needMode4($mode);
            list($v, $s) = Core::readNumber($t, 0);
            $r = Core::rescale($v, $s, $scale, $mode);
            if (Core::ndigits($r) > Core::MAX_DIGITS) {
                throw Err::range('範囲の外です', MigrateErrorCodes::NUMBER_TOO_LONG);
            }
            return Core::fmtDec($r, $scale);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_SET_SCALE, [$t, $scale, $mode]);
        }
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り） */
    public static function fitDecimal(string $t, int $prec, int $scale, int $mode): string
    {
        try {
            if ($prec < 1 || $prec > Core::MAX_DIGITS || $scale < 0 || $scale > $prec) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            self::needMode4($mode);
            list($v, $s) = Core::readNumber($t, 0);
            $r = Core::rescale($v, $s, $scale, $mode);
            // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
            $ip = N::fdiv(N::abs($r), N::pow10($scale));
            $digits = N::sign($ip) === 0 ? 0 : strlen(N::toStr($ip));
            if ($digits > $prec - $scale) {
                throw Err::range('範囲の外です', MigrateErrorCodes::DECIMAL_OVERFLOW);
            }
            return Core::fmtDec($r, $scale);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_FIT_DECIMAL, [$t, $prec, $scale, $mode]);
        }
    }

    /** 整数の型（8・16・32・64 ビット）に収まるか確かめる */
    public static function fitInt(string $t, int $bits, bool $signed): string
    {
        try {
            if ($bits !== 8 && $bits !== 16 && $bits !== 32 && $bits !== 64) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            list($v, $s) = Core::readNumber($t, 1);
            if ($signed) {
                if ($bits === 64) {
                    $lo = PHP_INT_MIN;
                    $hi = PHP_INT_MAX;
                } else {
                    $hi = (1 << ($bits - 1)) - 1;
                    $lo = -$hi - 1;
                }
            } else {
                $lo = 0;
                $hi = $bits === 64 ? N::ofDigits('18446744073709551615') : (1 << $bits) - 1;
            }
            if (N::cmp($v, $lo) < 0 || N::cmp($v, $hi) > 0) {
                throw Err::range('範囲の外です', MigrateErrorCodes::INT_OVERFLOW);
            }
            return N::toStr($v);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_FIT_INT, [$t, $bits, $signed]);
        }
    }

    /** 文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数） */
    public static function length(string $t, int $unit): int
    {
        try {
            if ($unit < 0 || $unit > 2) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            Core::surrogateFree($t);
            return Core::textLength($t, $unit);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_LENGTH, [$t, $unit]);
        }
    }

    /** 文字列を上限の長さに切る／誤りにする */
    public static function fitText(string $t, int $mx, int $unit, int $mode): string
    {
        try {
            if ($mx < 1) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            if ($mx > Core::MAX_LEN) {
                throw Err::range('範囲の外です', MigrateErrorCodes::VALUE_TOO_LARGE);
            }
            if ($unit < 0 || $unit > 2 || $mode < 0 || $mode > 1) {
                throw Err::invalid(null, '不正な値です', ComErrorCodes::BAD_ENUM);
            }
            Core::surrogateFree($t);
            $cps = Utf8::cps($t);
            $lens = [];
            foreach ($cps as $cp) {       // CP932 で表せない文字があれば、長さの判定より先に !INVALID
                $lens[] = Core::charLen($cp, $unit);
            }
            $n = count($cps);
            $total = 0;
            $k = 0;
            while ($k < $n && $total + $lens[$k] <= $mx) {
                $total += $lens[$k];
                $k++;
            }
            if ($k < $n && $mode === 1) {
                throw Err::range('範囲の外です', MigrateErrorCodes::TEXT_TOO_LONG);
            }
            if ($k === $n) {
                return $t;
            }
            return Utf8::fromCps(array_slice($cps, 0, $k));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_FIT_TEXT, [$t, $mx, $unit, $mode]);
        }
    }

    /** 決まった幅まで詰める（ゼロ埋めなど）。side 0 左に詰める・1 右に詰める */
    public static function pad(string $t, int $w, string $fill, int $side): string
    {
        try {
            if ($w < 0) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            if ($w > Core::MAX_LEN) {
                throw Err::range('範囲の外です', MigrateErrorCodes::VALUE_TOO_LARGE);
            }
            if (Utf8::length($fill) !== 1 || ($side !== 0 && $side !== 1)) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            $n = Utf8::length($t);
            if ($n >= $w) {
                return $t;
            }
            $f = str_repeat($fill, $w - $n);
            return $side === 0 ? $f . $t : $t . $f;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_PAD, [$t, $w, $fill, $side]);
        }
    }

    /** 文字列を切り出す（1 始まり・文字単位） */
    public static function substr(string $t, int $start, int $ln): string
    {
        try {
            if ($start < 1 || $ln < 0) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            if ($start > Core::MAX_LEN || $ln > Core::MAX_LEN) {
                throw Err::range('範囲の外です', MigrateErrorCodes::VALUE_TOO_LARGE);
            }
            if ($start === 1 && strlen($t) <= $ln) {
                return $t;
            }
            $cps = Utf8::cps($t);
            return Utf8::fromCps(array_slice($cps, $start - 1, $ln));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_SUBSTR, [$t, $start, $ln]);
        }
    }

    /** 区切り文字で分けて n 番目を取る */
    public static function splitPart(string $t, string $delim, int $idx): string
    {
        try {
            if ($delim === '' || $idx < 1) {
                throw Err::invalid(null, '不正な値です', MigrateErrorCodes::BAD_ARGUMENT);
            }
            if ($idx > Core::MAX_LEN) {
                throw Err::range('範囲の外です', MigrateErrorCodes::VALUE_TOO_LARGE);
            }
            $parts = explode($delim, $t);
            return $idx <= count($parts) ? $parts[$idx - 1] : '';
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_VALUE_SPLIT_PART, [$t, $delim, $idx]);
        }
    }
}
