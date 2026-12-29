<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ranking;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Ranking\ErrorCodes as RankingErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Ranking\ErrorCodes as LookCodes;

/**
 * 順位づけ（ranking.rank.*。順位・順位つきの表・上位 n 件・百分位順位・偏差値）。
 *
 * 小数は Scaled の「整数＋桁数」で持ち、浮動小数点を使わない。途中の値は 64 ビットを超えてよい（N・Big）。
 * 手本は Python 版 hikarikit/ranking/rank.py。仕様は docs/analytics.md。値が無いときは null。
 */
final class Rank
{
    private function __construct()
    {
    }

    /**
     * 各値の順位（入力の順）。order 0 は大きい順・1 は小さい順。ties 0 は同順位は最上位・1 は詰める・2 は平均・3 は入力の順に別順位。
     *
     * @param string[] $values
     * @return string[]
     */
    public static function rank(array $values, int $order, int $ties): array
    {
        try {
            [$xs] = Scaled::parseDlist($values);
            $o = Util::need01($order);
            $t = Util::needTies($ties);
            return Util::ranks($xs, $o, $t)[0];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RANK_RANK, [$values, $order, $ties]);
        }
    }

    /**
     * 表（名前・値）に順位を付けて順位の順に並べる。行は [名前, 値, 順位]。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function rankTable(array $table, int $order, int $ties): array
    {
        try {
            $rows = Scaled::needRows($table);
            $o = Util::need01($order);
            $t = Util::needTies($ties);
            [$xs] = Util::colDec($rows, 1);
            [$rk, $idx] = Util::ranks($xs, $o, $t);
            $out = [];
            foreach ($idx as $i) {
                $out[] = [$rows[$i][0], $rows[$i][1], $rk[$i]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RANK_RANK_TABLE, [$table, $order, $ties]);
        }
    }

    /**
     * 上位 n 件。行は [順位, 名前, 値]。withTies なら n 件目と同じ値の行も含める。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function topN(array $table, int $n, int $order, bool $withTies): array
    {
        try {
            $rows = Scaled::needRows($table);
            if ($n < 0) {
                throw Err::invalid(null, '件数が負です', RankingErrorCodes::TOP_N_NEGATIVE);
            }
            if ($n > Scaled::N_MAX) {
                throw Err::range('件数が多すぎます', RankingErrorCodes::TOP_N_TOO_LARGE);
            }
            $o = Util::need01($order);
            [$xs] = Util::colDec($rows, 1);
            [$rk, $idx] = Util::ranks($xs, $o, 0);
            if ($n === 0 || count($rows) === 0) {
                return [];
            }
            $cut = min($n, count($idx));
            if ($withTies) {
                while ($cut < count($idx) && $xs[$idx[$cut]] === $xs[$idx[$cut - 1]]) {
                    $cut++;
                }
            }
            $out = [];
            for ($j = 0; $j < $cut; $j++) {
                $i = $idx[$j];
                $out[] = [$rk[$i], $rows[$i][0], $rows[$i][1]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RANK_TOP_N, [$table, $n, $order, $withTies]);
        }
    }

    /**
     * 百分位順位（value より小さい値の数 ÷ (件数−1) × 100）。value が一覧に無い・件数が 2 未満なら null。
     *
     * @param string[] $values
     */
    public static function percentRank(array $values, string $value, int $digits, int $mode): ?string
    {
        try {
            [$xs, $S] = Scaled::parseDlist($values);
            [$vm, $vs] = Scaled::parseDec($value);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $S2 = max($S, $vs);
            $xs2 = Scaled::realign($xs, $S, $S2);
            $v2 = Scaled::rescale($vm, $vs, $S2);
            $n = count($xs2);
            if ($n < 2 || !in_array($v2, $xs2, true)) {
                return null;
            }
            $less = 0;
            foreach ($xs2 as $x) {
                if ($x < $v2) {
                    $less++;
                }
            }
            return Scaled::fmtDec(Scaled::scaledDiv($less * 100, $n - 1, 0, $d, $m), $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RANK_PERCENT_RANK, [$values, $value, $digits, $mode]);
        }
    }

    /**
     * 偏差値（50 + 10 × (x − 平均) ÷ 標準偏差。母集団。標準偏差が 0 なら全員 50）。
     *
     * @param string[] $values
     * @return string[]
     */
    public static function deviationScore(array $values, int $digits, int $mode): array
    {
        try {
            [$xs] = Scaled::parseDlist($values);
            $d = Scaled::pDigits($digits);
            $m = Scaled::pMode($mode);
            $n = count($xs);
            if ($n === 0) {
                return [];
            }
            [$w, $tt] = Util::ss($xs);
            $out = [];
            $base = 50 * Scaled::pow10($d);
            $zero = N::sign($w) === 0;
            foreach ($xs as $x) {
                if ($zero) {
                    $out[] = Scaled::fmtDec($base, $d);
                    continue;
                }
                // n·x − Σx（桁数 S のまま）。dev² は最大約 10^41（137 ビット）
                $dev = N::sub(N::mul($n, $x - $xs[0]), $tt);
                $v = Scaled::sqrtRatioRound(N::mul($dev, $dev), $w, $d + 1, $m);
                $out[] = Scaled::fmtAns(N::add($base, N::sign($dev) < 0 ? -$v : $v), $d);
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_RANK_DEVIATION_SCORE, [$values, $digits, $mode]);
        }
    }
}
