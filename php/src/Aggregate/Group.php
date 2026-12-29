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
 * キーごとの集計（aggregate.group.*）。手本は Python 版 hikarikit/aggregate/aggregate.py の Group。仕様は docs/analytics.md。
 */
final class Group
{
    private const KNOWN = ['order', 'digits', 'mode'];

    private function __construct()
    {
    }

    /**
     * キーごとの件数・合計・最小・最大・平均。行は [キー, 件数, 合計, 最小, 最大, 平均]。spec は order（first か asc）・digits・mode。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function groupBy(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::KNOWN);
            $order = $sp['order'] ?? 'first';
            $d = Spec::int($sp, 'digits', 0, Scaled::DIG_FRAC, 2);
            $m = Spec::int($sp, 'mode', 0, 3, 1);
            if ($order !== 'first' && $order !== 'asc') {
                throw Err::invalid('order', 'order は first か asc です', AggregateErrorCodes::BAD_ORDER);
            }
            [$xs, $S] = Util::colDec($rows, 1);
            if (count($rows) === 0) {
                return [];
            }
            $idx = [];
            $first = [];
            $g = [];
            foreach ($rows as $i => $r) {
                $key = 'k' . $r[0];
                if (!array_key_exists($key, $idx)) {
                    $idx[$key] = count($first);
                    $first[] = $r[0];
                    $g[] = [];
                }
                $g[$idx[$key]][] = $xs[$i];
            }
            $out = [];
            foreach (Util::orderKeys($first, $order) as $key) {
                $v = $g[$idx['k' . $key]];
                $t = N::sum($v);
                $out[] = [$key, (string) count($v), Scaled::fmtAns($t, $S), Scaled::fmtDec(min($v), $S), Scaled::fmtDec(max($v), $S),
                    Scaled::fmtDec(Scaled::scaledDiv($t, count($v), $S, $d, $m), $d)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_GROUP_GROUP_BY, [$table, $spec]);
        }
    }
}
