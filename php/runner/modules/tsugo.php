<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Tsugo\Combination;
use MileageTechno\HikariKit\Tsugo\Matcher;
use MileageTechno\HikariKit\Tsugo\MatchRow;

return [
    'tsugo.match.reconcile' => ['table table string', 'table', function ($l, $r, $spec) {
        $out = [];
        foreach (Matcher::reconcile($l, $r, $spec) as $row) {
            $out[] = $row->toList();
        }
        return $out;
    }],
    'tsugo.match.summary' => ['table', 'string', function ($t) {
        $rows = [];
        foreach ($t as $r) {
            $rows[] = new MatchRow($r[0], 0, 0, '');
        }
        return Matcher::summary($rows);
    }],
    'tsugo.combination.find' => ['list:long long string', 'string', function ($amounts, $target, $spec) {
        return implode('|', Combination::find($amounts, $target, $spec));
    }],
];
