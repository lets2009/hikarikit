<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Stats;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Stats\ErrorCodes as StatsErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Stats\ErrorCodes as LookCodes;

/**
 * 基本の統計（stats.basic.*。件数・合計・平均・中央値・最頻値・分位・分散・標準偏差・共分散・加重平均・平方根・端数処理）。
 *
 * 値の一覧は小数の文字列の配列（空の配列は 0 件）。小数は Scaled の「整数＋桁数」で持ち、浮動小数点を使わない。
 * 途中の値は 64 ビットを超えてよい（N・Big）。手本は Python 版 hikarikit/stats/basic.py。仕様は docs/analytics.md。
 * 値が無いときは null。
 */
final class Stats
{
    private function __construct()
    {
    }

    /**
     * 値 => 件数
     *
     * @param int[] $xs
     * @return array<int, int>
     */
    private static function modeCounts(array $xs): array
    {
        $cnt = [];
        foreach ($xs as $x) {
            $cnt[$x] = ($cnt[$x] ?? 0) + 1;
        }
        return $cnt;
    }

    /**
     * 昇順の $ys（整数）の p=a/b 分位を有理数 [分子, 分母] で返す。方法 1〜9 は Hyndman & Fan (1996)。
     * 途中の積（値 × 分母）は 64 ビットを超えてよい。
     *
     * @param int[] $ys
     * @return array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int|\MileageTechno\HikariKit\Bizcore\Big}
     */
    private static function quantileRat(array $ys, int $a, int $b, int $method): array
    {
        $n = count($ys);
        $X = function ($k) use ($ys, $n) {
            if ($k < 1) {
                return $ys[0];
            }
            if ($k > $n) {
                return $ys[$n - 1];
            }
            return $ys[$k - 1];
        };
        // n・a・b は小さい（n <= 10^5・a <= 10^4・b <= 10^4）ので、int の範囲に収まる
        if ($method === 1) {
            $j = intdiv($n * $a + $b - 1, $b);
            return [$X($j), 1];
        }
        if ($method === 2) {
            $na2 = $n * $a;
            if ($na2 % $b === 0) {
                $j = intdiv($na2, $b);
                return [N::add($X($j), $X($j + 1)), 2];
            }
            return [$X(intdiv($na2 + $b - 1, $b)), 1];
        }
        if ($method === 3) {
            $H = 2 * $n * $a - $b;
            $D2 = 2 * $b;
            $j = Arith::fdiv($H, $D2);
            $r = Arith::fmod($H, $D2);
            $gamma0 = ($r === 0 && $j % 2 === 0);
            return [$gamma0 ? $X($j) : $X($j + 1), 1];
        }
        $na = $n * $a;
        if ($method === 4) {
            $H = $na;
            $Dn = $b;
        } elseif ($method === 5) {
            $H = 2 * $na + $b;
            $Dn = 2 * $b;
        } elseif ($method === 6) {
            $H = ($n + 1) * $a;
            $Dn = $b;
        } elseif ($method === 7) {
            $H = ($n - 1) * $a + $b;
            $Dn = $b;
        } elseif ($method === 8) {
            $H = (3 * $n + 1) * $a + $b;
            $Dn = 3 * $b;
        } else {
            $H = (8 * $n + 2) * $a + 3 * $b;
            $Dn = 8 * $b;
        }
        $j = Arith::fdiv($H, $Dn);
        $r = Arith::fmod($H, $Dn);
        return [N::add(N::mul($X($j), $Dn - $r), N::mul($X($j + 1), $r)), $Dn];
    }

    /**
     * 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ [分子, 分母]
     *
     * @return array{0: int, 1: int}
     */
    private static function parseP(string $p): array
    {
        [$m, $s] = Scaled::parseDec($p);
        if ($s > 4 || $m < 0 || $m > Arith::pow10($s)) {
            throw Err::invalid(null, '位置は 0〜1（小数点以下 4 桁まで）です', StatsErrorCodes::BAD_QUANTILE_POSITION);
        }
        return [$m, Arith::pow10($s)];
    }

    private static function needMethod(int $method): int
    {
        if ($method < 1 || $method > 9) {
            throw Err::invalid(null, '方法は 1〜9 です', ComErrorCodes::BAD_ENUM);
        }
        return $method;
    }

    private static function needFlag(int $v): int
    {
        if ($v < 0 || $v > 1) {
            throw Err::invalid(null, '0 か 1 です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    /**
     * n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
     * 最大で n=10^5・|x−x0|<2×10^15 のとき約 4×10^40（136 ビット）。
     *
     * @param int[] $xs
     * @return int|\MileageTechno\HikariKit\Bizcore\Big
     */
    private static function ss(array $xs)
    {
        $n = count($xs);
        $t = 0;
        $q = 0;
        $x0 = $xs[0];
        foreach ($xs as $x) {
            $r = $x - $x0;      // |x| < 10^15 なので差は int に収まる
            $t = N::add($t, $r);
            $q = N::add($q, N::mul($r, $r));
        }
        return N::sub(N::mul($n, $q), N::mul($t, $t));
    }

    private static function varDen(int $n, int $kind): int
    {
        return $kind === 0 ? $n * $n : $n * ($n - 1);
    }

    public static function count(array $values): int
    {
        try {
            [$xs] = Scaled::parseDlist($values);
            return count($xs);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_COUNT, [$values]);
        }
    }

    public static function sum(array $values): string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            return Scaled::fmtAns(N::sum($xs), $S);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_SUM, [$values]);
        }
    }

    public static function min(array $values): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            return $xs ? Scaled::fmtDec(min($xs), $S) : null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MIN, [$values]);
        }
    }

    public static function max(array $values): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            return $xs ? Scaled::fmtDec(max($xs), $S) : null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MAX, [$values]);
        }
    }

    public static function range(array $values): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            return $xs ? Scaled::fmtDec(max($xs) - min($xs), $S) : null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_RANGE, [$values]);
        }
    }

    public static function mean(array $values, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (!$xs) {
                return null;
            }
            return Scaled::fmtDec(Scaled::scaledDiv(N::sum($xs), count($xs), $S, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MEAN, [$values, $digits, $mode]);
        }
    }

    public static function median(array $values, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (!$xs) {
                return null;
            }
            sort($xs);
            $n = count($xs);
            if ($n % 2 === 1) {
                return Scaled::fmtDec(Scaled::scaledDiv($xs[intdiv($n, 2)], 1, $S, $d, $m), $d);
            }
            return Scaled::fmtDec(Scaled::scaledDiv(N::add($xs[intdiv($n, 2) - 1], $xs[intdiv($n, 2)]), 2, $S, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MEDIAN, [$values, $digits, $mode]);
        }
    }

    public static function mode(array $values, int $tie): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $t = self::needFlag($tie);
            if (!$xs) {
                return null;
            }
            $cnt = self::modeCounts($xs);
            $mx = max($cnt);
            if ($mx === 1) {
                return null;
            }
            $cands = [];
            foreach ($cnt as $k => $c) {
                if ($c === $mx) {
                    $cands[] = $k;
                }
            }
            sort($cands);
            return Scaled::fmtDec($t === 0 ? $cands[0] : $cands[count($cands) - 1], $S);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MODE, [$values, $tie]);
        }
    }

    /** @return string[]|null */
    public static function modes(array $values): ?array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            if (!$xs) {
                return null;
            }
            $cnt = self::modeCounts($xs);
            $mx = max($cnt);
            if ($mx === 1) {
                return null;
            }
            $ks = [];
            foreach ($cnt as $k => $c) {
                if ($c === $mx) {
                    $ks[] = $k;
                }
            }
            sort($ks);
            $out = [];
            foreach ($ks as $k) {
                $out[] = Scaled::fmtDec($k, $S);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_MODES, [$values]);
        }
    }

    public static function quantile(array $values, string $p, int $method, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            [$num, $den] = self::parseP($p);
            $meth = self::needMethod($method);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (!$xs) {
                return null;
            }
            sort($xs);
            [$n_, $dn] = self::quantileRat($xs, $num, $den, $meth);
            return Scaled::fmtDec(Scaled::scaledDiv($n_, $dn, $S, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_QUANTILE, [$values, $p, $method, $digits, $mode]);
        }
    }

    public static function iqr(array $values, int $method, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $meth = self::needMethod($method);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (!$xs) {
                return null;
            }
            sort($xs);
            [$n1, $d1] = self::quantileRat($xs, 1, 4, $meth);
            [$n3, $d3] = self::quantileRat($xs, 3, 4, $meth);
            return Scaled::fmtDec(
                Scaled::scaledDiv(N::sub(N::mul($n3, $d1), N::mul($n1, $d3)), N::mul($d1, $d3), $S, $d, $m),
                $d
            );
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_IQR, [$values, $method, $digits, $mode]);
        }
    }

    public static function variance(array $values, int $kind, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $k = self::needFlag($kind);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $n = count($xs);
            if ($n === 0 || ($k === 1 && $n < 2)) {
                return null;
            }
            return Scaled::fmtDec(Scaled::scaledDiv(self::ss($xs), self::varDen($n, $k), 2 * $S, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_VARIANCE, [$values, $kind, $digits, $mode]);
        }
    }

    public static function stddev(array $values, int $kind, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $k = self::needFlag($kind);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $n = count($xs);
            if ($n === 0 || ($k === 1 && $n < 2)) {
                return null;
            }
            return Scaled::fmtDec(
                Scaled::sqrtRatioRound(self::ss($xs), N::mul(self::varDen($n, $k), N::pow10(2 * $S)), $d, $m),
                $d
            );
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_STDDEV, [$values, $kind, $digits, $mode]);
        }
    }

    public static function covariance(array $xsIn, array $ysIn, int $kind, int $digits, int $mode): ?string
    {
        try {
            [$xs, $sx] = Scaled::parseDlist($xsIn);
            [$ys, $sy] = Scaled::parseDlist($ysIn);
            $k = self::needFlag($kind);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (count($xs) !== count($ys)) {
                throw Err::invalid(null, '件数が違います', StatsErrorCodes::COUNT_MISMATCH);
            }
            $n = count($xs);
            if ($n === 0 || ($k === 1 && $n < 2)) {
                return null;
            }
            $tx = 0;
            $ty = 0;
            $q = 0;
            for ($i = 0; $i < $n; $i++) {
                $rx = $xs[$i] - $xs[0];
                $ry = $ys[$i] - $ys[0];
                $tx = N::add($tx, $rx);
                $ty = N::add($ty, $ry);
                $q = N::add($q, N::mul($rx, $ry));
            }
            return Scaled::fmtDec(
                Scaled::scaledDiv(N::sub(N::mul($n, $q), N::mul($tx, $ty)), self::varDen($n, $k), $sx + $sy, $d, $m),
                $d
            );
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_COVARIANCE, [$xsIn, $ysIn, $kind, $digits, $mode]);
        }
    }

    public static function weightedMean(array $values, array $weights, int $digits, int $mode): ?string
    {
        try {
            [$xs, $sx] = Scaled::parseDlist($values);
            [$ws] = Scaled::parseDlist($weights);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (count($xs) !== count($ws)) {
                throw Err::invalid(null, '件数が違います', StatsErrorCodes::COUNT_MISMATCH);
            }
            foreach ($ws as $w) {
                if ($w < 0) {
                    throw Err::invalid(null, '重みが負です', StatsErrorCodes::NEGATIVE_WEIGHT);
                }
            }
            if (!$xs) {
                return null;
            }
            $num = 0;
            foreach ($xs as $i => $x) {
                $num = N::add($num, N::mul($x, $ws[$i]));
            }
            $tw = N::sum($ws);
            if (N::sign($tw) === 0) {
                return null;
            }
            return Scaled::fmtDec(Scaled::scaledDiv($num, $tw, $sx, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_WEIGHTED_MEAN, [$values, $weights, $digits, $mode]);
        }
    }

    public static function sqrt(string $value, int $digits, int $mode): string
    {
        try {
            [$mm, $s] = Scaled::parseDec($value);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if ($mm < 0) {
                throw Err::invalid(null, '負の値の平方根です', BizcoreErrorCodes::NEGATIVE_SQRT);
            }
            return Scaled::fmtDec(Scaled::sqrtRatioRound($mm, Arith::pow10($s), $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_SQRT, [$value, $digits, $mode]);
        }
    }

    public static function round(string $value, int $digits, int $mode): string
    {
        try {
            [$mm, $s] = Scaled::parseDec($value);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if ($d >= $s) {
                return Scaled::fmtDec(Scaled::ck(N::mul($mm, Arith::pow10($d - $s))), $d);
            }
            return Scaled::fmtDec(Arith::roundDiv($mm, Arith::pow10($s - $d), $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_BASIC_ROUND, [$value, $digits, $mode]);
        }
    }
}
