<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
 *
 * 端数処理の番号（どのモジュールも同じ）:
 *   0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
 *   **負の数は 0 を中心に対称**（絶対値で処理して符号を戻す）。4 は使う関数だけが受ける。
 *
 * PHP の int は 64 ビット。あふれると float になるので、**あふれうる計算の前に判定する**（mulFits・addFits など）か、Big を使う。
 * muldiv は a×b÷c。途中の積は Big で計算し、答えが 64 ビット（とその関数の範囲）に入るなら答えを返す。
 */
final class Arith
{
    const INT64_MAX = PHP_INT_MAX;
    const INT32_MAX = 2147483647;
    const INT32_MIN = -2147483648;

    const ROUND_DOWN = 0;
    const HALF_UP = 1;
    const ROUND_UP = 2;
    const HALF_EVEN = 3;
    const HALF_DOWN = 4;

    private function __construct()
    {
    }

    /** 10 の累乗（0〜18） */
    const POW10 = [1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000, 10000000000, 100000000000,
        1000000000000, 10000000000000, 100000000000000, 1000000000000000, 10000000000000000, 100000000000000000,
        1000000000000000000];

    /** 空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない） */
    public static function isAsciiDigits(string $s): bool
    {
        return $s !== '' && preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /** |x| が 2^63−1 を超えたら !RANGE（64 ビットの最小値 −2^63 も使わない）。x を返す。Big も受ける */
    public static function checkI64($x, ?HikariKitError $error = null): int
    {
        if ($x instanceof Big) {
            if (!$x->fitsI64()) {
                throw $error ?? Err::range('64 ビットの整数に入りません', BizcoreErrorCodes::INT64_OVERFLOW);
            }
            return (int) $x->toInt();
        }
        if ($x === PHP_INT_MIN) {
            throw $error ?? Err::range('64 ビットの整数に入りません', BizcoreErrorCodes::INT64_OVERFLOW);
        }
        return $x;
    }

    /** long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1） */
    public static function checkLongArg(int $x): int
    {
        if ($x === PHP_INT_MIN) {
            throw Err::invalid(null, '64 ビットの最小値は受けません', ComErrorCodes::INT64_MIN);
        }
        return $x;
    }

    /** 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID */
    public static function checkRoundMode(int $mode, bool $allowHalfDown = false): int
    {
        if ($mode < 0 || $mode > ($allowHalfDown ? 4 : 3)) {
            throw Err::invalid(null, '端数処理の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        return $mode;
    }

    // ---- あふれの判定（PHP の int があふれて float になる前に調べる）
    /** a + b が 64 ビット（−2^63 を含む）に収まるか */
    public static function addFits(int $a, int $b): bool
    {
        return $b >= 0 ? $a <= PHP_INT_MAX - $b : $a >= PHP_INT_MIN - $b;
    }

    /** a × b が 64 ビット（|積| <= 2^63−1）に収まるか */
    public static function mulFits(int $a, int $b): bool
    {
        if ($a === 0 || $b === 0) {
            return true;
        }
        if ($a === PHP_INT_MIN || $b === PHP_INT_MIN) {
            return false;
        }
        $x = $a < 0 ? -$a : $a;
        $y = $b < 0 ? -$b : $b;
        return $x <= intdiv(PHP_INT_MAX, $y);
    }

    /** a × b（収まらなければ !RANGE） */
    public static function mulChecked(int $a, int $b): int
    {
        if (!self::mulFits($a, $b)) {
            throw Err::range('積が 64 ビットに入りません', BizcoreErrorCodes::INT64_OVERFLOW);
        }
        return $a * $b;
    }

    /** a + b（収まらなければ !RANGE） */
    public static function addChecked(int $a, int $b): int
    {
        if (!self::addFits($a, $b) || $a + $b === PHP_INT_MIN) {
            throw Err::range('和が 64 ビットに入りません', BizcoreErrorCodes::INT64_OVERFLOW);
        }
        return $a + $b;
    }

    /** 10^k（k は 0〜18。外は !RANGE） */
    public static function pow10(int $k): int
    {
        if ($k < 0 || $k > 18) {
            throw Err::range('桁が大きすぎます', BizcoreErrorCodes::INT64_OVERFLOW);
        }
        return self::POW10[$k];
    }

    /** 床の割り算（b > 0） */
    public static function fdiv(int $a, int $b): int
    {
        $q = intdiv($a, $b);
        return ($a % $b) < 0 ? $q - 1 : $q;
    }

    /** 床の余り（b > 0。0 以上） */
    public static function fmod(int $a, int $b): int
    {
        $r = $a % $b;
        return $r < 0 ? $r + $b : $r;
    }

    // ---- 端数処理
    /**
     * n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。
     * n は int か Big。答えは int（64 ビットに入らなければ !RANGE）。
     *
     * @param int|Big $n
     * @param int|Big $d
     */
    public static function roundDiv($n, $d, int $mode): int
    {
        return self::checkI64(self::roundDivBig($n, $d, $mode));
    }

    /**
     * roundDiv の答えを Big で返す版（答えが 64 ビットに入らないかもしれないとき）。n・d は int か Big。
     *
     * @param int|Big $n
     * @param int|Big $d
     * @return int|Big 64 ビットに入るなら int（−2^63 は Big）、入らなければ Big
     */
    public static function roundDivBig($n, $d, int $mode)
    {
        if (is_int($n) && is_int($d) && $n !== PHP_INT_MIN) {
            if ($d <= 0) {
                throw Err::invalid(null, '割る数が 0 以下です', BizcoreErrorCodes::BAD_DIVISOR);
            }
            if ($mode < 0 || $mode > 4) {
                throw Err::invalid(null, '端数処理の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $a = $n < 0 ? -$n : $n;
            $q = intdiv($a, $d);
            $r = $a - $q * $d;
            if ($r !== 0 && $mode !== self::ROUND_DOWN) {
                if ($mode === self::ROUND_UP) {
                    $up = true;
                } else {
                    // 2r と d の比べ（2r があふれないように r と d−r で比べる）
                    $rest = $d - $r;
                    if ($r !== $rest) {
                        $up = $r > $rest;
                    } elseif ($mode === self::HALF_UP) {
                        $up = true;
                    } elseif ($mode === self::HALF_EVEN) {
                        $up = ($q % 2) === 1;
                    } else {
                        $up = false;
                    }
                }
                if ($up) {
                    $q++;
                }
            }
            return $n < 0 ? -$q : $q;
        }
        $nb = Big::of($n);
        $db = Big::of($d);
        if ($db->sign() <= 0) {
            throw Err::invalid(null, '割る数が 0 以下です', BizcoreErrorCodes::BAD_DIVISOR);
        }
        if ($mode < 0 || $mode > 4) {
            throw Err::invalid(null, '端数処理の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        $neg = $nb->isNeg();
        $a = $nb->abs();
        list($q, $r) = $a->tdivmod($db);
        if (!$r->isZero() && $mode !== self::ROUND_DOWN) {
            if ($mode === self::ROUND_UP) {
                $up = true;
            } else {
                $c = Big::cmp($r->mul(2), $db);
                if ($c !== 0) {
                    $up = $c > 0;
                } elseif ($mode === self::HALF_UP) {
                    $up = true;
                } elseif ($mode === self::HALF_EVEN) {
                    $up = !$q->isEven();
                } else {
                    $up = false;
                }
            }
            if ($up) {
                $q = $q->add(1);
            }
        }
        if ($neg) {
            $q = $q->neg();
        }
        $i = $q->toInt();
        return ($i === null || $i === PHP_INT_MIN) ? $q : $i;
    }

    /**
     * a × b ÷ c（c > 0）を端数処理した整数。途中の積は 64 ビットを超えてよい。答えの絶対値が limit（既定 2^63−1）を超えたら !RANGE。
     * a・b・c は int か Big。
     *
     * @param int|Big $a
     * @param int|Big $b
     * @param int|Big $c
     */
    public static function muldiv($a, $b, $c, int $mode, int $limit = PHP_INT_MAX): int
    {
        if (is_int($a) && is_int($b) && is_int($c) && self::mulFits($a, $b)) {
            $v = self::roundDivBig($a * $b, $c, $mode);
        } else {
            $v = self::roundDivBig(Big::of($a)->mul($b), $c, $mode);
        }
        return self::limited($v, $limit);
    }

    /**
     * 答え v（int か Big）の絶対値が limit を超えたら !RANGE。int にして返す
     *
     * @param int|Big $v
     */
    public static function limited($v, int $limit = PHP_INT_MAX): int
    {
        if ($v instanceof Big) {
            if (Big::cmp($v->abs(), $limit) > 0) {
                throw Err::range('答えが範囲に入りません', BizcoreErrorCodes::ANSWER_OUT_OF_RANGE);
            }
            return (int) $v->toInt();
        }
        if ($v === PHP_INT_MIN || $v > $limit || $v < -$limit) {
            throw Err::range('答えが範囲に入りません', BizcoreErrorCodes::ANSWER_OUT_OF_RANGE);
        }
        return $v;
    }

    /** n（0 以上）の平方根の整数部（整数だけのニュートン法。浮動小数点を使わない） */
    public static function isqrt(int $n): int
    {
        if ($n < 0) {
            throw Err::invalid(null, '負の数の平方根です', BizcoreErrorCodes::NEGATIVE_SQRT);
        }
        if ($n === 0) {
            return 0;
        }
        $bits = 0;
        $t = $n;
        while ($t > 0) {
            $bits++;
            $t >>= 1;
        }
        $x = 1 << intdiv($bits + 1, 2);   // √n 以上（n < 2^63 なら 2^32 以下）
        while (true) {
            $y = intdiv($x + intdiv($n, $x), 2);
            if ($y >= $x) {
                return $x;
            }
            $x = $y;
        }
    }

    /**
     * 文字列の中の整数（spec・表の欄など）。形は `-?[0-9]+`（ASCII だけ。`+`・空白・全角は不可）で 18 桁まで。
     * 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（rangeIsError なら !RANGE）。
     */
    public static function parseAsciiInt(string $s, ?int $lo = null, ?int $hi = null, ?string $where = null, bool $rangeIsError = false): int
    {
        if (preg_match('/\A-?[0-9]+\z/', $s) !== 1 || strlen(ltrim($s, '-')) > 18) {
            throw Err::invalid($where, '整数ではありません', BizcoreErrorCodes::NOT_INTEGER);
        }
        $v = (int) $s;
        if ($lo !== null && $v < $lo) {
            throw Err::invalid($where, '範囲の外です', BizcoreErrorCodes::INTEGER_NOT_ALLOWED);
        }
        if ($hi !== null && $v > $hi) {
            if ($rangeIsError) {
                throw Err::range('範囲の外です', BizcoreErrorCodes::INTEGER_TOO_LARGE);
            }
            throw Err::invalid($where, '範囲の外です', BizcoreErrorCodes::INTEGER_NOT_ALLOWED);
        }
        return $v;
    }
}
