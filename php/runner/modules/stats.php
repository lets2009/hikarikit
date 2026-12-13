<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Stats\Stats;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _stats() */
return [
    'stats.basic.count' => ['list:string', 'int', function ($a) {
        return Stats::count($a);
    }],
    'stats.basic.sum' => ['list:string', 'string', function ($a) {
        return Stats::sum($a);
    }],
    'stats.basic.min' => ['list:string', 'string', function ($a) {
        return Stats::min($a);
    }],
    'stats.basic.max' => ['list:string', 'string', function ($a) {
        return Stats::max($a);
    }],
    'stats.basic.range' => ['list:string', 'string', function ($a) {
        return Stats::range($a);
    }],
    'stats.basic.mean' => ['list:string int enum', 'string', function ($a, $b, $c) {
        return Stats::mean($a, $b, $c);
    }],
    'stats.basic.median' => ['list:string int enum', 'string', function ($a, $b, $c) {
        return Stats::median($a, $b, $c);
    }],
    'stats.basic.mode' => ['list:string enum', 'string', function ($a, $b) {
        return Stats::mode($a, $b);
    }],
    'stats.basic.modes' => ['list:string', 'list:string', function ($a) {
        return Stats::modes($a);
    }],
    'stats.basic.quantile' => ['list:string string enum int enum', 'string', function ($a, $b, $c, $d, $e) {
        return Stats::quantile($a, $b, $c, $d, $e);
    }],
    'stats.basic.iqr' => ['list:string enum int enum', 'string', function ($a, $b, $c, $d) {
        return Stats::iqr($a, $b, $c, $d);
    }],
    'stats.basic.variance' => ['list:string enum int enum', 'string', function ($a, $b, $c, $d) {
        return Stats::variance($a, $b, $c, $d);
    }],
    'stats.basic.stddev' => ['list:string enum int enum', 'string', function ($a, $b, $c, $d) {
        return Stats::stddev($a, $b, $c, $d);
    }],
    'stats.basic.covariance' => ['list:string list:string enum int enum', 'string', function ($a, $b, $c, $d, $e) {
        return Stats::covariance($a, $b, $c, $d, $e);
    }],
    'stats.basic.weighted_mean' => ['list:string list:string int enum', 'string', function ($a, $b, $c, $d) {
        return Stats::weightedMean($a, $b, $c, $d);
    }],
    'stats.basic.sqrt' => ['string int enum', 'string', function ($a, $b, $c) {
        return Stats::sqrt($a, $b, $c);
    }],
    'stats.basic.round' => ['string int enum', 'string', function ($a, $b, $c) {
        return Stats::round($a, $b, $c);
    }],
];
