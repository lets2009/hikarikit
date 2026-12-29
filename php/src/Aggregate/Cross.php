<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as AggregateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Aggregate\ErrorCodes as LookCodes;

/**
 * クロス集計（aggregate.cross.*）。手本は Python 版 hikarikit/aggregate/aggregate.py の Cross。仕様は docs/analytics.md。
 */
final class Cross
{
    private const KNOWN = ['agg', 'order', 'total', 'label'];

    private function __construct()
    {
    }

    /**
     * 行のキー × 列のキーの集計表。行は [行キー, 各列の値…（total=1 なら行の合計も）]、先頭行は見出し。spec は agg（sum か count）・order（first か asc）・total・label。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function crosstab(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::KNOWN);
            $agg = $sp['agg'] ?? 'sum';
            $order = $sp['order'] ?? 'first';
            $total = Spec::int($sp, 'total', 0, 1, 0);
            $label = $sp['label'] ?? '合計';
            if ($agg !== 'sum' && $agg !== 'count') {
                throw Err::invalid('agg', 'agg は sum か count です', AggregateErrorCodes::BAD_AGG);
            }
            if ($order !== 'first' && $order !== 'asc') {
                throw Err::invalid('order', 'order は first か asc です', AggregateErrorCodes::BAD_ORDER);
            }
            $need = $agg === 'sum' ? 3 : 2;
            foreach ($rows as $r) {
                if (count($r) < $need) {
                    throw Err::invalid(null, '行の列が足りません', AggregateErrorCodes::ROW_TOO_SHORT);
                }
            }
            $isSum = $agg === 'sum';
            if ($isSum) {
                [$xs, $S] = Util::colDec($rows, 2);
            } else {
                $xs = array_fill(0, count($rows), 0);
                $S = 0;
            }
            if (count($rows) === 0) {
                return [];
            }
            // キーは文字列のまま保つ（"1" のような整数の形のキーが int になるのを避けるため、添字を別に持つ）
            $rIdx = [];
            $cIdx = [];
            $rFirst = [];
            $cFirst = [];
            foreach ($rows as $r) {
                if (!array_key_exists('k' . $r[0], $rIdx)) {
                    $rIdx['k' . $r[0]] = count($rFirst);
                    $rFirst[] = $r[0];
                }
                if (!array_key_exists('k' . $r[1], $cIdx)) {
                    $cIdx['k' . $r[1]] = count($cFirst);
                    $cFirst[] = $r[1];
                }
            }
            $rkeys = Util::orderKeys($rFirst, $order);
            $ckeys = Util::orderKeys($cFirst, $order);
            $cell = [];
            foreach ($rows as $i => $r) {
                $a = $rIdx['k' . $r[0]];
                $b = $cIdx['k' . $r[1]];
                $cur = $cell[$a][$b] ?? 0;
                $cell[$a][$b] = N::add($cur, $isSum ? $xs[$i] : 1);
            }
            $f = function ($v) use ($isSum, $S): string {
                return $isSum ? Scaled::fmtAns($v, $S) : (string) N::ck($v);
            };
            $head = array_merge([''], $ckeys);
            if ($total === 1) {
                $head[] = $label;
            }
            $out = [$head];
            $coltot = array_fill(0, count($ckeys), 0);
            $grand = 0;
            foreach ($rkeys as $rkey) {
                $a = $rIdx['k' . $rkey];
                $line = [$rkey];
                $rt = 0;
                foreach ($ckeys as $j => $ckey) {
                    $v = $cell[$a][$cIdx['k' . $ckey]] ?? 0;
                    $line[] = $f($v);
                    $rt = N::add($rt, $v);
                    $coltot[$j] = N::add($coltot[$j], $v);
                }
                $grand = N::add($grand, $rt);
                if ($total === 1) {
                    $line[] = $f($rt);
                }
                $out[] = $line;
            }
            if ($total === 1) {
                $line = [$label];
                foreach ($coltot as $v) {
                    $line[] = $f($v);
                }
                $line[] = $f($grand);
                $out[] = $line;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CROSS_CROSSTAB, [$table, $spec]);
        }
    }
}
