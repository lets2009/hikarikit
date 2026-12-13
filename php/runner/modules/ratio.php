<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Ratio\Rate;
use MileageTechno\HikariKit\Ratio\Series;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _ratio() */
return [
    'ratio.rate.percent' => ['string string enum int enum', 'string', function ($a, $b, $c, $d, $e) {
        return Rate::percent($a, $b, $c, $d, $e);
    }],
    'ratio.rate.share' => ['list:string int enum', 'list:string', function ($a, $b, $c) {
        return Rate::share($a, $b, $c);
    }],
    'ratio.rate.share_fit' => ['list:string int', 'list:string', function ($a, $b) {
        return Rate::shareFit($a, $b);
    }],
    'ratio.rate.growth' => ['string string int enum', 'string', function ($a, $b, $c, $d) {
        return Rate::growth($a, $b, $c, $d);
    }],
    'ratio.rate.achievement' => ['string string string int enum', 'string', function ($a, $b, $c, $d, $e) {
        return Rate::achievement($a, $b, $c, $d, $e);
    }],
    'ratio.rate.contribution' => ['list:string list:string enum int enum', 'list:string', function ($a, $b, $c, $d, $e) {
        return Rate::contribution($a, $b, $c, $d, $e);
    }],
    'ratio.rate.series_change' => ['table int int enum', 'table', function ($a, $b, $c, $d) {
        return Rate::seriesChange($a, $b, $c, $d);
    }],
    'ratio.series.moving_average' => ['list:string int int int enum', 'list:string', function ($a, $b, $c, $d, $e) {
        return Series::movingAverage($a, $b, $c, $d, $e);
    }],
    'ratio.series.cumulative' => ['list:string', 'list:string', function ($a) {
        return Series::cumulative($a);
    }],
    'ratio.series.cumulative_share' => ['list:string int enum', 'list:string', function ($a, $b, $c) {
        return Series::cumulativeShare($a, $b, $c);
    }],
    'ratio.series.index' => ['list:string int int enum', 'list:string', function ($a, $b, $c, $d) {
        return Series::index($a, $b, $c, $d);
    }],
];
