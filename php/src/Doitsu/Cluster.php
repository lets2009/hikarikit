<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu;

use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Doitsu\ErrorCodes as LookCodes;

/** 1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。 */
final class Cluster
{
    private function __construct()
    {
    }

    /**
     * 表 $rows の各件をまとまりに束ね、件番号の順に GroupRow を返す。
     *
     * @param array<int, string[]> $rows
     * @return GroupRow[]
     * @throws HikariKitDoitsuException spec・列・比べる組の数が不正なとき
     */
    public static function group(array $rows, string $spec): array
    {
        try {
            [$sp, $norms, $edges] = Engine::prepare($rows, $spec);
            $n = count($norms);
            $parent = $n > 0 ? range(0, $n - 1) : [];
            $find = function (int $x) use (&$parent): int {
                while ($parent[$x] !== $x) {
                    $parent[$x] = $parent[$parent[$x]];
                    $x = $parent[$x];
                }
                return $x;
            };
            $best = array_fill(0, $n, null);
            foreach ($edges as [$i, $j, $s]) {
                $ri = $find($i);
                $rj = $find($j);
                if ($ri !== $rj) {
                    if ($ri < $rj) {
                        $parent[$rj] = $ri;
                    } else {
                        $parent[$ri] = $rj;
                    }
                }
                foreach ([[$i, $j], [$j, $i]] as [$a, $b]) {
                    $cur = $best[$a];
                    if ($cur === null || $s > $cur[0] || ($s === $cur[0] && $b < $cur[1])) {
                        $best[$a] = [$s, $b];
                    }
                }
            }
            $out = [];
            for ($i = 0; $i < $n; $i++) {
                $rep = $find($i);
                $rs = $rep === $i ? 100 : Engine::score($norms[$i], $norms[$rep], $sp['fields'])[0];
                if ($best[$i] === null) {
                    $out[] = new GroupRow($i + 1, $rep + 1, $rep + 1, $rs, 0, 0);
                } else {
                    $out[] = new GroupRow($i + 1, $rep + 1, $rep + 1, $rs, $best[$i][1] + 1, $best[$i][0]);
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLUSTER_GROUP, [$rows, $spec]);
        }
    }

    /**
     * 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に PairRow で返す。
     *
     * @param array<int, string[]> $rows
     * @return PairRow[]
     * @throws HikariKitDoitsuException spec・列・比べる組の数が不正なとき
     */
    public static function pairs(array $rows, string $spec): array
    {
        try {
            [$sp, , $edges] = Engine::prepare($rows, $spec);
            $out = [];
            foreach ($edges as [$i, $j, $s, $per]) {
                $out[] = new PairRow($i + 1, $j + 1, $s, Engine::fmtPer($sp['fields'], $per));
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLUSTER_PAIRS, [$rows, $spec]);
        }
    }
}
