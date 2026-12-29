<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ranking;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Ranking\ErrorCodes as RankingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Ranking\ErrorCodes as LookCodes;

/**
 * ABC 分析（ranking.abc.*。分類・集計・パレート）。手本は Python 版 hikarikit/ranking/rank.py の Abc。仕様は docs/analytics.md。
 */
final class Abc
{
    private const KNOWN = ['a', 'b', 'edge', 'digits', 'mode'];

    private function __construct()
    {
    }

    /**
     * spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。
     *
     * @param array<string, string> $sp
     */
    private static function pct2(array $sp, string $name): int
    {
        [$mm, $sc] = Scaled::sDec($sp, $name);
        if ($sc > 2) {
            throw Err::invalid($name, '小数点以下は 2 桁までです', RankingErrorCodes::PERCENT_TOO_MANY_DECIMALS);
        }
        return $mm * Arith::POW10[2 - $sc];
    }

    private static function pct2Arg(string $s): int
    {
        [$mm, $sc] = Scaled::parseDec($s);
        if ($sc > 2) {
            throw Err::invalid(null, '小数点以下は 2 桁までです', RankingErrorCodes::PERCENT_TOO_MANY_DECIMALS);
        }
        return $mm * Arith::POW10[2 - $sc];
    }

    /**
     * ABC 分析。行は [順位, 名前, 金額, 構成比, 累積構成比, 区分]。境目 a・b は会社・業界ごとに違うので既定値を持たない。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function classify(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::KNOWN, ['a', 'b']);
            $a100 = self::pct2($sp, 'a');
            $b100 = self::pct2($sp, 'b');
            if (!(0 < $a100 && $a100 < $b100 && $b100 <= 10000)) {
                throw Err::invalid('b', '境目は 0 < a < b <= 100 です', RankingErrorCodes::BAD_ABC_BOUNDARY);
            }
            $edge = Spec::int($sp, 'edge', 0, 1, 0);
            $d = Spec::int($sp, 'digits', 0, Scaled::DIG_FRAC, 2);
            $m = Spec::int($sp, 'mode', 0, 3, 1);
            [$xs, $S] = Util::colDec($rows, 1);
            foreach ($xs as $x) {
                if ($x < 0) {
                    throw Err::invalid(null, '金額が負です', RankingErrorCodes::NEGATIVE_AMOUNT);
                }
            }
            if (count($rows) === 0) {
                return [];
            }
            $total = N::sum($xs);
            if (N::sign($total) === 0) {
                throw Err::invalid(null, '合計が 0 です', RankingErrorCodes::TOTAL_ZERO);
            }
            $idx = Util::orderIdx($xs, 0);
            $out = [];
            $cum = 0;
            $rk = 0;
            $at = N::mul($a100, $total);
            $bt = N::mul($b100, $total);
            foreach ($idx as $i) {
                $rk++;
                $before = $cum;
                $cum = N::add($cum, $xs[$i]);
                $ref = $edge === 0 ? $cum : $before;
                $lhs = N::mul($ref, 10000);
                if ($edge === 0) {
                    $cls = N::cmp($lhs, $at) <= 0 ? 'A' : (N::cmp($lhs, $bt) <= 0 ? 'B' : 'C');
                } else {
                    $cls = N::cmp($lhs, $at) < 0 ? 'A' : (N::cmp($lhs, $bt) < 0 ? 'B' : 'C');
                }
                $share = Scaled::scaledDiv($xs[$i] * 100, $total, 0, $d, $m);
                $cs = Scaled::scaledDiv(N::mul($cum, 100), $total, 0, $d, $m);
                $out[] = [(string) $rk, $rows[$i][0], Scaled::fmtDec($xs[$i], $S), Scaled::fmtDec($share, $d), Scaled::fmtDec($cs, $d), $cls];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ABC_CLASSIFY, [$table, $spec]);
        }
    }

    /**
     * classify の結果の区分ごとの集計。行は [区分, 件数, 金額, 構成比]（A・B・C の 3 行）。合計が 0 なら null。
     *
     * @param array<int, array<int, string>> $result
     * @return array<int, array<int, string>>|null
     */
    public static function summary(array $result, int $digits, int $mode): ?array
    {
        try {
            $rows = Scaled::needRows($result);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            [$xs, $S] = Util::colDec($rows, 2);
            foreach ($rows as $r) {
                if (count($r) < 6 || !in_array($r[5], ['A', 'B', 'C'], true)) {
                    throw Err::invalid(null, 'classify の結果の形ではありません', RankingErrorCodes::BAD_CLASSIFY_RESULT);
                }
            }
            $cnt = ['A' => 0, 'B' => 0, 'C' => 0];
            $amt = ['A' => 0, 'B' => 0, 'C' => 0];
            $total = 0;
            foreach ($rows as $k => $r) {
                $c = $r[5];
                $cnt[$c]++;
                $amt[$c] = N::add($amt[$c], $xs[$k]);
                $total = N::add($total, $xs[$k]);
            }
            if (N::sign($total) === 0) {
                return null;
            }
            $out = [];
            foreach (['A', 'B', 'C'] as $c) {
                $out[] = [$c, (string) $cnt[$c], Scaled::fmtAns($amt[$c], $S),
                    Scaled::fmtDec(Scaled::scaledDiv(N::mul($amt[$c], 100), $total, 0, $d, $m), $d)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ABC_SUMMARY, [$result, $digits, $mode]);
        }
    }

    /**
     * 累積構成比が pct（%。小数点以下 2 桁まで）に達するまでの件数（金額の大きい順）。合計が 0 なら null。
     *
     * @param string[] $values
     */
    public static function paretoCount(array $values, string $pct): ?int
    {
        try {
            [$xs] = Scaled::parseDlist($values);
            $p = self::pct2Arg($pct);
            if (!(0 < $p && $p <= 10000)) {
                throw Err::invalid(null, '累積構成比は 0 より大きく 100 以下です', RankingErrorCodes::BAD_PARETO_PERCENT);
            }
            foreach ($xs as $x) {
                if ($x < 0) {
                    throw Err::invalid(null, '金額が負です', RankingErrorCodes::NEGATIVE_AMOUNT);
                }
            }
            $total = N::sum($xs);
            if (N::sign($total) === 0) {
                return null;
            }
            $pt = N::mul($p, $total);
            rsort($xs);
            $cum = 0;
            $k = 0;
            foreach ($xs as $x) {
                $k++;
                $cum = N::add($cum, $x);
                if (N::cmp(N::mul($cum, 10000), $pt) >= 0) {
                    return $k;
                }
            }
            return count($xs);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_ABC_PARETO_COUNT, [$values, $pct]);
        }
    }
}
