<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ranking;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Ranking\ErrorCodes as RankingErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * ranking の内部の部品（表の読み取り・順位の付け方）。Python 版 ranking/rank.py の先頭の小さな関数に当たる。
 *
 * @internal
 */
final class Util
{
    private function __construct()
    {
    }

    /**
     * 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。
     *
     * @param array<int, array<int, string>> $rows
     * @return array{0: int[], 1: int}
     */
    public static function colDec(array $rows, int $c): array
    {
        $ps = [];
        foreach ($rows as $r) {
            if (count($r) <= $c) {
                throw Err::invalid(null, '行の列が足りません', RankingErrorCodes::ROW_TOO_SHORT);
            }
            $ps[] = Scaled::parseDec($r[$c]);
        }
        if (count($ps) === 0) {
            return [[], 0];
        }
        $S = 0;
        foreach ($ps as $p) {
            $S = max($S, $p[1]);
        }
        $out = [];
        foreach ($ps as $p) {
            $out[] = Scaled::rescale($p[0], $p[1], $S);
        }
        return [$out, $S];
    }

    public static function need01(int $v): int
    {
        if ($v < 0 || $v > 1) {
            throw Err::invalid(null, '0 か 1 です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    public static function needTies(int $v): int
    {
        if ($v < 0 || $v > 3) {
            throw Err::invalid(null, '同順位の付け方は 0〜3 です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    /**
     * 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。
     *
     * @param int[] $xs
     * @return int[]
     */
    public static function orderIdx(array $xs, int $order): array
    {
        $n = count($xs);
        if ($n === 0) {
            return [];
        }
        $idx = range(0, $n - 1);
        if ($order === 0) {
            usort($idx, function ($a, $b) use ($xs) {
                return ($xs[$b] <=> $xs[$a]) ?: ($a <=> $b);
            });
        } else {
            usort($idx, function ($a, $b) use ($xs) {
                return ($xs[$a] <=> $xs[$b]) ?: ($a <=> $b);
            });
        }
        return $idx;
    }

    /**
     * 各要素の順位（文字列）を入力の順に返す。[順位の配列, 順位順の添字]
     *
     * @param int[] $xs
     * @return array{0: string[], 1: int[]}
     */
    public static function ranks(array $xs, int $order, int $ties): array
    {
        $idx = self::orderIdx($xs, $order);
        $n = count($xs);
        $out = $n === 0 ? [] : array_fill(0, $n, '');
        $pos = 0;
        $dense = 0;
        while ($pos < $n) {
            $q = $pos;
            while ($q < $n && $xs[$idx[$q]] === $xs[$idx[$pos]]) {
                $q++;
            }
            $dense++;
            $k = $q - $pos;
            for ($t = $pos; $t < $q; $t++) {
                if ($ties === 0) {
                    $r = (string) ($pos + 1);
                } elseif ($ties === 1) {
                    $r = (string) $dense;
                } elseif ($ties === 2) {
                    $v2 = 2 * ($pos + 1) + $k - 1;
                    $r = intdiv($v2, 2) . '.' . ($v2 % 2 !== 0 ? '5' : '0');
                } else {
                    $r = (string) ($t + 1);
                }
                $out[$idx[$t]] = $r;
            }
            $pos = $q;
        }
        return [$out, $idx];
    }

    /**
     * n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。
     *
     * @param int[] $xs
     * @return array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int|\MileageTechno\HikariKit\Bizcore\Big}
     */
    public static function ss(array $xs): array
    {
        $n = count($xs);
        $t = 0;
        $q = 0;
        foreach ($xs as $x) {
            $r = $x - $xs[0];
            $t = N::add($t, $r);
            $q = N::add($q, N::mul($r, $r));
        }
        return [N::sub(N::mul($n, $q), N::mul($t, $t)), $t];
    }
}
