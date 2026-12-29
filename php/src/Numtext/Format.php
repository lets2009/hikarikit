<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Numtext\ErrorCodes as NumtextErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Numtext\ErrorCodes as LookCodes;

/** 固定小数・負の金額・万億の形・単位の書き出しと換算。 */
final class Format
{
    const UNIT_FACTOR = [1, 1000, 10000, 1000000, 10000000, 100000000];   // 円・千円・万円・百万円・千万円・億円

    private function __construct()
    {
    }

    /** int の絶対値の文字列（−2^63 は呼ぶ前に除いてある） */
    private static function absStr(int $v): string
    {
        return (string) ($v < 0 ? -$v : $v);
    }

    /**
     * 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。withComma なら整数部を 3 桁区切り。
     * -123450・scale 2・区切りあり → `-1,234.50`。
     */
    public static function fixed(int $value, int $scale, bool $withComma): string
    {
        try {
            Arith::checkLongArg($value);
            if ($scale < 0 || $scale > 18) {
                throw Err::invalid(null, '小数点以下の桁数が 0〜18 の外です', NumtextErrorCodes::SCALE_OUT_OF_RANGE);
            }
            $neg = $value < 0;
            $s = str_pad(self::absStr($value), $scale + 1, '0', STR_PAD_LEFT);
            if ($scale > 0) {
                $ip = Str::sub($s, 0, strlen($s) - $scale);
                $fp = Str::sub($s, strlen($s) - $scale);
            } else {
                $ip = $s;
                $fp = '';
            }
            if ($withComma) {
                $ip = Util::commas($ip);
            }
            return ($neg ? '-' : '') . $ip . ($scale > 0 ? '.' . $fp : '');
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_FIXED, [$value, $scale, $withComma]);
        }
    }

    /** 負の金額の書き方（3 桁区切りつき）。style: 0 `-1,234`・1 `▲1,234`・2 `△1,234`・3 `(1,234)`。0 以上は符号なし。 */
    public static function negative(int $amount, int $style): string
    {
        try {
            Util::checkEnum($style, 4);
            Arith::checkLongArg($amount);
            $s = Util::commas(self::absStr($amount));
            if ($amount >= 0) {
                return $s;
            }
            return ['-' . $s, '▲' . $s, '△' . $s, '(' . $s . ')'][$style];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_NEGATIVE, [$amount, $style]);
        }
    }

    /** `3億5,000万` の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）。 */
    public static function manOku(int $amount, int $style): string
    {
        try {
            Util::checkEnum($style, 2);
            Arith::checkLongArg($amount);
            $a = $amount < 0 ? -$amount : $amount;
            if ($a >= 10000000000000000) {
                throw Err::range('範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            $parts = [[intdiv($a, 1000000000000), '兆'], [intdiv($a, 100000000) % 10000, '億'],
                [intdiv($a, 10000) % 10000, '万'], [$a % 10000, '']];
            $s = '';
            foreach ($parts as $p) {
                if ($p[0] !== 0) {
                    $s .= Util::commas((string) $p[0]) . $p[1];
                }
            }
            if ($s === '') {
                $s = '0';
            }
            if ($style === 1) {
                $s .= '円';
            }
            return ($amount < 0 ? '-' : '') . $s;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_MAN_OKU, [$amount, $style]);
        }
    }

    /**
     * 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。
     * |amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE。
     */
    public static function toUnit(int $amount, int $unit, int $scale, int $rounding): int
    {
        try {
            Util::checkEnum($unit, 6);
            Util::checkMode($rounding);
            Arith::checkLongArg($amount);
            if ($scale < 0 || $scale > 9) {
                throw Err::invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes::BAD_DIGITS);
            }
            if (N::cmp(N::abs($amount), Util::AMOUNT_LIMIT) >= 0) {
                throw Err::range('金額が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            $v = N::roundDiv(N::mul($amount, N::pow10($scale)), self::UNIT_FACTOR[$unit], $rounding);
            if (N::cmp(N::abs($v), Util::FIXED_LIMIT) >= 0) {
                throw Err::range('結果が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            return (int) $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_TO_UNIT, [$amount, $unit, $scale, $rounding]);
        }
    }

    /** 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。toUnit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE。 */
    public static function fromUnit(int $value, int $scale, int $unit, int $rounding): int
    {
        try {
            Util::checkEnum($unit, 6);
            Util::checkMode($rounding);
            Arith::checkLongArg($value);
            if ($scale < 0 || $scale > 9) {
                throw Err::invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes::BAD_DIGITS);
            }
            if (N::cmp(N::abs($value), Util::FIXED_LIMIT) >= 0) {
                throw Err::range('値が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            $v = N::roundDiv(N::mul($value, self::UNIT_FACTOR[$unit]), N::pow10($scale), $rounding);
            if (N::cmp(N::abs($v), Util::AMOUNT_LIMIT) >= 0) {
                throw Err::range('結果が範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            return (int) $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_FROM_UNIT, [$value, $scale, $unit, $rounding]);
        }
    }
}
