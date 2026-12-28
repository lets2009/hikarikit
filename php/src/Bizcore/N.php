<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 「int か Big」の混ざった整数の演算（Python の整数のように、あふれずに計算する部品）。
 *
 * PHP の int は 64 ビットで、あふれると float になってしまう。途中の値が 64 ビットを超えうる計算は、
 * ここの add・sub・mul・divmod などを通す。値は **int（|x| <= PHP_INT_MAX）か Big（それより大きいとき）** で、
 * 結果は必ず「int に収まるなら int」にそろえる（PHP_INT_MIN は int で持たない）ので、== ではなく {@see N::eq}・{@see N::cmp} で比べる。
 * 速い道（int 同士）は PHP の演算とあふれの判定だけ。大きいときだけ {@see Big}（自前の多倍長）に回る。
 *
 * 端数処理は {@see Arith::roundDiv} などと同じ決まり（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入。負は 0 を中心に対称）。
 *
 * @internal
 */
final class N
{
    /** @var array<int, int|Big> */
    private static $pow10 = [];

    private function __construct()
    {
    }

    /** Big を「int に収まるなら int」にそろえる @return int|Big */
    public static function norm(Big $b)
    {
        $v = $b->toInt();
        return ($v === null || $v === PHP_INT_MIN) ? $b : $v;
    }

    /** @param int|Big $a @param int|Big $b @return int|Big */
    public static function add($a, $b)
    {
        if (is_int($a) && is_int($b)) {
            // 桁あふれしない足し算だけを整数で行う（あふれるときは Big）
            if ($b >= 0 ? $a <= PHP_INT_MAX - $b : $a >= PHP_INT_MIN - $b) {
                $r = $a + $b;
                if ($r !== PHP_INT_MIN) {
                    return $r;
                }
            }
        }
        return self::norm(Big::of($a)->add($b));
    }

    /** @param int|Big $a @param int|Big $b @return int|Big */
    public static function sub($a, $b)
    {
        if (is_int($a) && is_int($b)) {
            if ($b >= 0 ? $a >= PHP_INT_MIN + $b : $a <= PHP_INT_MAX + $b) {
                $r = $a - $b;
                if ($r !== PHP_INT_MIN) {
                    return $r;
                }
            }
        }
        return self::norm(Big::of($a)->sub($b));
    }

    /** @param int|Big $a @param int|Big $b @return int|Big */
    public static function mul($a, $b)
    {
        if (is_int($a) && is_int($b)) {
            $r = array_product([$a, $b]);
            if (is_int($r) && $r !== PHP_INT_MIN) {
                return $r;
            }
        }
        return self::norm(Big::of($a)->mul($b));
    }

    /** @param int|Big $a @return int|Big */
    public static function neg($a)
    {
        return is_int($a) ? -$a : self::norm($a->neg());
    }

    /** @param int|Big $a @return int|Big */
    public static function abs($a)
    {
        return self::sign($a) < 0 ? self::neg($a) : $a;
    }

    /** @param int|Big $a */
    public static function sign($a): int
    {
        return is_int($a) ? $a <=> 0 : $a->sign();
    }

    /** @param int|Big $a @param int|Big $b */
    public static function cmp($a, $b): int
    {
        return is_int($a) && is_int($b) ? $a <=> $b : Big::cmp($a, $b);
    }

    /** @param int|Big $a @param int|Big $b */
    public static function eq($a, $b): bool
    {
        return self::cmp($a, $b) === 0;
    }

    /** @param int|Big $a @param int|Big $b @return int|Big */
    public static function max($a, $b)
    {
        return self::cmp($a, $b) >= 0 ? $a : $b;
    }

    /** @param int|Big $a @param int|Big $b @return int|Big */
    public static function min($a, $b)
    {
        return self::cmp($a, $b) <= 0 ? $a : $b;
    }

    /** 偶数か。 @param int|Big $a */
    public static function isEven($a): bool
    {
        return is_int($a) ? ($a & 1) === 0 : $a->isEven();
    }

    /**
     * 0 の方へ切り捨てる商と、被除数と同じ符号の余り。b は 0 でない（0 なら \DivisionByZeroError）。
     * @param int|Big $a @param int|Big $b @return array{0: int|Big, 1: int|Big}
     */
    public static function tdivmod($a, $b): array
    {
        if (is_int($a) && is_int($b)) {
            $q = intdiv($a, $b);
            return [$q, $a - $q * $b];
        }
        [$q, $r] = Big::of($a)->tdivmod($b);
        return [self::norm($q), self::norm($r)];
    }

    /**
     * 床の商と、割る数と同じ符号の余り（Python の divmod）。b は 0 でない。
     * @param int|Big $a @param int|Big $b @return array{0: int|Big, 1: int|Big}
     */
    public static function divmod($a, $b): array
    {
        [$q, $r] = self::tdivmod($a, $b);
        if (self::sign($r) !== 0 && (self::sign($r) < 0) !== (self::sign($b) < 0)) {
            $q = self::sub($q, 1);
            $r = self::add($r, $b);
        }
        return [$q, $r];
    }

    /** 床の商（Python の //）。 @param int|Big $a @param int|Big $b @return int|Big */
    public static function fdiv($a, $b)
    {
        return self::divmod($a, $b)[0];
    }

    /** 割る数と同じ符号の余り（Python の %）。 @param int|Big $a @param int|Big $b @return int|Big */
    public static function fmod($a, $b)
    {
        return self::divmod($a, $b)[1];
    }

    /** 0 の方へ切り捨てる商。 @param int|Big $a @param int|Big $b @return int|Big */
    public static function tdiv($a, $b)
    {
        return self::tdivmod($a, $b)[0];
    }

    /** 10 の k 乗（k >= 0）。 @return int|Big */
    public static function pow10(int $k)
    {
        if (!isset(self::$pow10[$k])) {
            self::$pow10[$k] = $k <= 18 ? Arith::POW10[$k] : self::norm(Big::pow10($k));
        }
        return self::$pow10[$k];
    }

    /** @param int|Big $a */
    public static function toStr($a): string
    {
        return is_int($a) ? (string) $a : $a->toString();
    }

    /** 数字だけの文字列（ASCII の 0〜9・空でない）を数にする。 @return int|Big */
    public static function ofDigits(string $digits, bool $neg = false)
    {
        $d = ltrim($digits, '0');
        if ($d === '') {
            return 0;
        }
        if (strlen($d) <= 18) {
            return $neg ? -((int) $d) : (int) $d;
        }
        return self::norm(Big::ofString(($neg ? '-' : '') . $d));
    }

    /** 64 ビット（|x| <= 2^63−1）に収まるか。 @param int|Big $a */
    public static function fits($a): bool
    {
        return is_int($a);
    }

    /** |x| が 2^63−1 を超えたら !RANGE。int で返す。 @param int|Big $x */
    public static function ck($x, ?HikariKitError $error = null): int
    {
        if (!is_int($x)) {
            throw $error ?? Err::range('64 ビットの整数に入りません', BizcoreErrorCodes::INT64_OVERFLOW);
        }
        return $x;
    }

    /** n の和（int か Big の配列）。 @param array<int|Big> $xs @return int|Big */
    public static function sum(array $xs)
    {
        $t = 0;
        foreach ($xs as $x) {
            $t = self::add($t, $x);
        }
        return $t;
    }

    /**
     * n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。答えは int か Big。
     * @param int|Big $n @param int|Big $d @return int|Big
     */
    public static function roundDiv($n, $d, int $mode)
    {
        if (self::sign($d) <= 0) {
            throw Err::invalid(null, '割る数が 0 以下です', BizcoreErrorCodes::BAD_DIVISOR);
        }
        if ($mode < 0 || $mode > 4) {
            throw Err::invalid(null, '端数処理の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        $neg = self::sign($n) < 0;
        $a = $neg ? self::neg($n) : $n;
        [$q, $r] = self::tdivmod($a, $d);
        if (self::sign($r) === 0 || $mode === Arith::ROUND_DOWN) {
            $up = false;
        } elseif ($mode === Arith::ROUND_UP) {
            $up = true;
        } else {
            $c = self::cmp(self::sub($r, self::sub($d, $r)), 0);   // 2r と d の比べ = r と d−r の比べ
            if ($c !== 0) {
                $up = $c > 0;
            } elseif ($mode === Arith::HALF_UP) {
                $up = true;
            } elseif ($mode === Arith::HALF_EVEN) {
                $up = !self::isEven($q);
            } else {
                $up = false;
            }
        }
        $v = $up ? self::add($q, 1) : $q;
        return $neg ? self::neg($v) : $v;
    }

    /**
     * a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit（既定 2^63−1）を超えたら !RANGE。
     * @param int|Big $a @param int|Big $b @param int|Big $c
     */
    public static function muldiv($a, $b, $c, int $mode, int $limit = PHP_INT_MAX): int
    {
        $v = self::roundDiv(self::mul($a, $b), $c, $mode);
        if (!is_int($v) || $v > $limit || $v < -$limit) {
            throw Err::range('答えが範囲に入りません', BizcoreErrorCodes::ANSWER_OUT_OF_RANGE);
        }
        return $v;
    }

    /** n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない）。 @param int|Big $n @return int|Big */
    public static function isqrt($n)
    {
        if (self::sign($n) < 0) {
            throw Err::invalid(null, '負の数の平方根です', BizcoreErrorCodes::NEGATIVE_SQRT);
        }
        if (self::sign($n) === 0) {
            return 0;
        }
        $x = self::pow10(intdiv(strlen(self::toStr($n)) + 1, 2));   // √n 以上
        while (true) {
            $y = self::fdiv(self::add($x, self::fdiv($n, $x)), 2);
            if (self::cmp($y, $x) >= 0) {
                return $x;
            }
            $x = $y;
        }
    }
}
