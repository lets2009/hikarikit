<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;

/**
 * 小数の文字列（`12.345`・`-0.5`）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
 *
 * 書き方は `-?[0-9]+(\.[0-9]+)?`（ASCII の数字だけ。`+`・`.5`・`5.`・指数・全角・桁区切りは不可）。
 * Python 版は整数に上限が無いので、64 ビットに入らない値も返す。PHP 版は int で返す関数（parseDecimal・parseDecimalParts）が
 * 64 ビットに入らない値を !RANGE にする。Python の呼び出しが値を取り出したあとで別の検査をする場合（検査の順で答えが変わる場合）は、
 * 桁数を先に確かめるか、Big で返す版（parseDecimalBig・parseDecimalPartsBig）を使う。
 */
final class Decimal
{
    private const RE = '/\A(-?)([0-9]+)(?:\.([0-9]+))?\z/';

    private function __construct()
    {
    }

    /**
     * 小数の文字列 → [符号つきの整数, 小数点以下の桁数]（整数は 64 ビットに入らなければ Big）。`-1.50` → [-150, 2]。形の誤りは !INVALID@where。
     *
     * @return array{0: int|Big, 1: int}
     */
    public static function parseDecimalPartsBig(string $s, ?string $where = null): array
    {
        if (preg_match(self::RE, $s, $m) !== 1) {
            throw Err::invalid($where, '小数ではありません', BizcoreErrorCodes::NOT_DECIMAL);
        }
        $frac = isset($m[3]) ? $m[3] : '';
        $digits = $m[2] . $frac;
        $neg = $m[1] === '-';
        $t = ltrim($digits, '0');
        if (strlen($t) <= 18) {
            $v = $t === '' ? 0 : (int) $t;
            return [$neg ? -$v : $v, strlen($frac)];
        }
        $b = Big::ofString($digits);
        if ($neg) {
            $b = $b->neg();
        }
        $i = $b->toInt();
        return [($i === null || $i === PHP_INT_MIN) ? $b : $i, strlen($frac)];
    }

    /**
     * 小数の文字列 → [符号つきの整数, 小数点以下の桁数]。整数が 64 ビットに入らなければ !RANGE。
     *
     * @return array{0: int, 1: int}
     */
    public static function parseDecimalParts(string $s, ?string $where = null): array
    {
        list($v, $f) = self::parseDecimalPartsBig($s, $where);
        return [Arith::checkI64($v), $f];
    }

    /**
     * 小数の文字列を 10^scale 倍の整数（Big かもしれない）にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
     * 整数部（先頭の 0 を除く）が maxIntDigits 桁を超えるときは !INVALID@where。
     *
     * @return int|Big
     */
    public static function parseDecimalBig(string $s, int $scale, bool $allowNeg = false, ?string $where = null, ?int $maxIntDigits = null)
    {
        if (preg_match(self::RE, $s, $m) !== 1 || ($m[1] === '-' && !$allowNeg)) {
            throw Err::invalid($where, '小数ではありません', BizcoreErrorCodes::NOT_DECIMAL);
        }
        $ip = $m[2];
        $fp = isset($m[3]) ? $m[3] : '';
        if (strlen($fp) > $scale) {
            throw Err::invalid($where, '小数点以下の桁が多すぎます', BizcoreErrorCodes::TOO_MANY_DECIMALS);
        }
        if ($maxIntDigits !== null && strlen(ltrim($ip, '0')) > $maxIntDigits) {
            throw Err::invalid($where, '桁が多すぎます', BizcoreErrorCodes::TOO_MANY_INT_DIGITS);
        }
        $digits = ltrim($ip, '0') . str_pad($fp, $scale, '0');
        $digits = ltrim($digits, '0');
        $neg = $m[1] === '-';
        if (strlen($digits) <= 18) {
            $v = $digits === '' ? 0 : (int) $digits;
            return $neg ? -$v : $v;
        }
        $b = Big::ofString($digits);
        if ($neg) {
            $b = $b->neg();
        }
        $i = $b->toInt();
        return ($i === null || $i === PHP_INT_MIN) ? $b : $i;
    }

    /** parseDecimalBig の int 版。値が 64 ビットに入らなければ !RANGE */
    public static function parseDecimal(string $s, int $scale, bool $allowNeg = false, ?string $where = null, ?int $maxIntDigits = null): int
    {
        return Arith::checkI64(self::parseDecimalBig($s, $scale, $allowNeg, $where, $maxIntDigits));
    }

    /**
     * 10^scale 倍の整数 v（int か Big）を小数の文字列にする（`formatDecimal(-150, 2)` → `-1.50`）。
     * trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。
     *
     * @param int|Big $v
     */
    public static function formatDecimal($v, int $scale, bool $trim = false): string
    {
        $s = $v instanceof Big ? $v->toString() : (string) $v;
        $neg = $s !== '' && $s[0] === '-';
        if ($neg) {
            $s = Str::sub($s, 1);
        }
        if ($scale > 0) {
            $s = str_pad($s, $scale + 1, '0', STR_PAD_LEFT);
            $ip = Str::sub($s, 0, strlen($s) - $scale);
            $f = Str::sub($s, strlen($s) - $scale);
            if ($trim) {
                $f = rtrim($f, '0');
            }
            $s = $ip . ($f !== '' ? '.' . $f : '');
        }
        $zero = ltrim($s, '0.') === '';
        return $neg && !$zero ? '-' . $s : $s;
    }
}
