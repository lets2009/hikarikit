<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Doitsu\Cluster;
use MileageTechno\HikariKit\Doitsu\Score;

return [
    'doitsu.score.pair' => ['list:string list:string string', 'string', function ($a, $b, $spec) {
        return (string) Score::pair($a, $b, $spec);
    }],
    'doitsu.cluster.group' => ['table string', 'table', function ($t, $spec) {
        $out = [];
        foreach (Cluster::group($t, $spec) as $r) {
            $out[] = $r->toList();
        }
        return $out;
    }],
    'doitsu.cluster.pairs' => ['table string', 'table', function ($t, $spec) {
        $out = [];
        foreach (Cluster::pairs($t, $spec) as $r) {
            $out[] = $r->toList();
        }
        return $out;
    }],
];
