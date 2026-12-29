<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ratio;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Ratio\ErrorCodes as RatioErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Ratio\ErrorCodes as LookCodes;

/**
 * 割合・伸び率（ratio.rate.*。割合・構成比・最大剰余法・伸び率・達成率・寄与度・期の比較）。
 *
 * 小数は Scaled の「整数＋桁数」で持ち、浮動小数点を使わない。途中の値は 64 ビットを超えてよい（N・Big）。
 * 手本は Python 版 hikarikit/ratio/rate.py。仕様は docs/analytics.md。値が無い（分母が 0 など）ときは null。
 */
final class Rate
{
    /** percent の単位: 0 百分率・1 千分率・2 割合（そのまま） */
    private const UNITS = [100, 1000, 1];

    private function __construct()
    {
    }

    /** 期の書き方（年 YYYY か年月 YYYY-MM）→ [種類, 通し番号]。0000 年は !RANGE。 */
    private static function seriesKey(string $s): array
    {
        $len = strlen($s);
        if ($len === 4 && self::digs($s)) {
            $y = (int) $s;
            if ($y < 1) {
                throw Err::range('0000 年は扱えません', RatioErrorCodes::YEAR_ZERO);
            }
            return [0, $y];
        }
        if ($len === 7 && $s[4] === '-' && self::digs(substr($s, 0, 4)) && self::digs(substr($s, 5))) {
            $y = (int) substr($s, 0, 4);
            $mo = (int) substr($s, 5);
            if ($mo < 1 || $mo > 12) {
                throw Err::invalid(null, '月が不正です', RatioErrorCodes::BAD_PERIOD_MONTH);
            }
            if ($y < 1) {
                throw Err::range('0000 年は扱えません', RatioErrorCodes::YEAR_ZERO);
            }
            return [1, $y * 12 + $mo - 1];
        }
        throw Err::invalid(null, '期の書き方が不正です', RatioErrorCodes::BAD_PERIOD_TEXT);
    }

    private static function digs(string $s): bool
    {
        return preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /** numer ÷ denom（単位 unit）。denom が 0 なら null。 */
    public static function percent(string $numer, string $denom, int $unit, int $digits, int $mode): ?string
    {
        try {
            [$nm, $ns] = Scaled::parseDec($numer);
            [$dm, $ds] = Scaled::parseDec($denom);
            if ($unit < 0 || $unit > 2) {
                throw Err::invalid(null, '単位は 0〜2 です', ComErrorCodes::BAD_ENUM);
            }
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if ($dm === 0) {
                return null;
            }
            return Scaled::fmtDec(Util::decRatio($nm, $ns, $dm, $ds, self::UNITS[$unit], $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_PERCENT, [$numer, $denom, $unit, $digits, $mode]);
        }
    }

    /**
     * 構成比（各値 ÷ 合計 × 100）。合計が 0 なら null。
     *
     * @param string[] $values
     * @return string[]|null
     */
    public static function share(array $values, int $digits, int $mode): ?array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (count($xs) === 0) {
                return [];
            }
            $total = N::sum($xs);
            if (N::sign($total) === 0) {
                return null;
            }
            $out = [];
            foreach ($xs as $x) {
                $out[] = Scaled::fmtDec(Util::decRatio($x, $S, $total, $S, 100, $d, $m), $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_SHARE, [$values, $digits, $mode]);
        }
    }

    /**
     * 合計がちょうど 100 になる構成比（最大剰余法）。値は 0 以上。合計が 0 なら null。
     *
     * @param string[] $values
     * @return string[]|null
     */
    public static function shareFit(array $values, int $digits): ?array
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            foreach ($xs as $x) {
                if ($x < 0) {
                    throw Err::invalid(null, '値が負です', RatioErrorCodes::NEGATIVE_VALUE);
                }
            }
            $n = count($xs);
            if ($n === 0) {
                return [];
            }
            $total = N::sum($xs);
            if (N::sign($total) === 0) {
                return null;
            }
            $u = 100 * Scaled::pow10($d);
            $fl = [];
            $rem = [];
            $sumFl = 0;
            foreach ($xs as $x) {
                [$q, $r] = N::divmod(N::mul($x, $u), $total);
                $fl[] = $q;
                $rem[] = $r;
                $sumFl = N::add($sumFl, $q);
            }
            $left = N::sub($u, $sumFl);
            $order = range(0, $n - 1);
            usort($order, function ($a, $b) use ($rem) {
                return N::cmp($rem[$b], $rem[$a]) ?: ($a <=> $b);
            });
            for ($j = 0; $j < $left; $j++) {
                $fl[$order[$j]] = N::add($fl[$order[$j]], 1);
            }
            $out = [];
            foreach ($fl as $v) {
                $out[] = Scaled::fmtDec($v, $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_SHARE_FIT, [$values, $digits]);
        }
    }

    /** 伸び率（(今期 − 前期) ÷ |前期| × 100）。前期が 0 なら null。 */
    public static function growth(string $current, string $previous, int $digits, int $mode): ?string
    {
        try {
            [$cm, $cs] = Scaled::parseDec($current);
            [$pm, $ps] = Scaled::parseDec($previous);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $s = max($cs, $ps);
            $c = Scaled::rescale($cm, $cs, $s);
            $p = Scaled::rescale($pm, $ps, $s);
            if ($p === 0) {
                return null;
            }
            return Scaled::fmtDec(Util::decRatio($c - $p, $s, $p < 0 ? -$p : $p, $s, 100, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_GROWTH, [$current, $previous, $digits, $mode]);
        }
    }

    /** 達成率（実績 ÷ 目標 × 100）。cap（上限。空なら無し）を超えたら cap。目標が 0 なら null。 */
    public static function achievement(string $actual, string $target, string $cap, int $digits, int $mode): ?string
    {
        try {
            [$am, $as] = Scaled::parseDec($actual);
            [$tm, $ts] = Scaled::parseDec($target);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $capv = null;
            if ($cap !== '') {
                [$cm, $cs] = Scaled::parseDec($cap);
                if ($cm < 0) {
                    throw Err::invalid(null, '上限が負です', RatioErrorCodes::NEGATIVE_VALUE);
                }
                $capv = Scaled::divRoundNock($cm, 1, $d - $cs, $m);       // 上限は 64 ビットに入らなくてよい（比べるだけ）
            }
            if ($am < 0 || $tm < 0) {
                throw Err::invalid(null, '実績・目標が負です', RatioErrorCodes::NEGATIVE_VALUE);
            }
            if ($tm === 0) {
                return null;
            }
            $v = Util::decRatio($am, $as, $tm, $ts, 100, $d, $m);
            if ($capv !== null && N::cmp($v, $capv) > 0) {
                $v = $capv;
            }
            return Scaled::fmtAns($v, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_ACHIEVEMENT, [$actual, $target, $cap, $digits, $mode]);
        }
    }

    /**
     * 寄与度（各項目の増減 ÷ 前期の合計（kind 0）か 全体の増減（kind 1）× 100）。分母が 0 なら null。
     *
     * @param string[] $current
     * @param string[] $previous
     * @return string[]|null
     */
    public static function contribution(array $current, array $previous, int $kind, int $digits, int $mode): ?array
    {
        try {
            [$cs, $sc] = Scaled::parseDlist($current);
            [$ps, $sp] = Scaled::parseDlist($previous);
            $k = Util::needFlag($kind);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            if (count($cs) !== count($ps)) {
                throw Err::invalid(null, '件数が違います', RatioErrorCodes::COUNT_MISMATCH);
            }
            if (count($cs) === 0) {
                return [];
            }
            $s = max($sc, $sp);
            $cs2 = Scaled::realign($cs, $sc, $s);
            $ps2 = Scaled::realign($ps, $sp, $s);
            $cAll = N::sum($cs2);
            $pAll = N::sum($ps2);
            $den = $k === 0 ? $pAll : N::sub($cAll, $pAll);
            if (N::sign($den) === 0) {
                return null;
            }
            $out = [];
            foreach ($cs2 as $i => $c) {
                $out[] = Scaled::fmtDec(Util::decRatio($c - $ps2[$i], $s, $den, $s, 100, $d, $m), $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_CONTRIBUTION, [$current, $previous, $kind, $digits, $mode]);
        }
    }

    /**
     * 期の比較（lag 期前との比と伸び率）。行は [期, 値, lag 期前の値, 比（%）, 伸び率（%）]。期は年 YYYY か年月 YYYY-MM。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function seriesChange(array $table, int $lag, int $digits, int $mode): array
    {
        try {
            $rows = Scaled::needRows($table);
            if ($lag < 1 || $lag > 1200) {
                throw Err::invalid(null, '期数は 1〜1200 です', RatioErrorCodes::BAD_LAG);
            }
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            foreach ($rows as $r) {
                if (count($r) < 2) {
                    throw Err::invalid(null, '行の列が足りません', RatioErrorCodes::ROW_TOO_SHORT);
                }
            }
            $keys = [];
            foreach ($rows as $r) {
                $keys[] = self::seriesKey($r[0]);
            }
            [$xs, $S] = Util::colDec($rows, 1);
            if (count($rows) === 0) {
                return [];
            }
            $kind0 = $keys[0][0];
            foreach ($keys as $k) {
                if ($k[0] !== $kind0) {
                    throw Err::invalid(null, '期の書き方がそろっていません', RatioErrorCodes::PERIOD_STYLE_MIXED);
                }
            }
            $pos = [];
            foreach ($keys as $i => $k) {
                if (array_key_exists($k[1], $pos)) {
                    throw Err::invalid(null, '同じ期が 2 回あります', RatioErrorCodes::DUPLICATE_PERIOD);
                }
                $pos[$k[1]] = $xs[$i];
            }
            $out = [];
            foreach ($rows as $i => $r) {
                $x = $xs[$i];
                $key = $keys[$i][1] - $lag;
                if (!array_key_exists($key, $pos)) {
                    $out[] = [$r[0], Scaled::fmtDec($x, $S), '', '', ''];
                    continue;
                }
                $base = $pos[$key];
                if ($base === 0) {
                    $out[] = [$r[0], Scaled::fmtDec($x, $S), Scaled::fmtDec($base, $S), '', ''];
                } else {
                    $ratio = Util::decRatio($x, $S, $base, $S, 100, $d, $m);
                    $growth = Util::decRatio($x - $base, $S, $base < 0 ? -$base : $base, $S, 100, $d, $m);
                    $out[] = [$r[0], Scaled::fmtDec($x, $S), Scaled::fmtDec($base, $S), Scaled::fmtDec($ratio, $d), Scaled::fmtDec($growth, $d)];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RATE_SERIES_CHANGE, [$table, $lag, $digits, $mode]);
        }
    }
}
