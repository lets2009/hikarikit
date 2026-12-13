<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Aggregate\Age;
use MileageTechno\HikariKit\Aggregate\Cross;
use MileageTechno\HikariKit\Aggregate\Group;
use MileageTechno\HikariKit\Aggregate\Histogram;
use MileageTechno\HikariKit\Aggregate\Period;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _aggregate() */
return [
    'aggregate.period.period_of' => ['string enum string', 'string', function ($a, $b, $c) {
        return Period::periodOf($a, $b, $c);
    }],
    'aggregate.period.list_periods' => ['string string enum string', 'list:string', function ($a, $b, $c, $d) {
        return Period::listPeriods($a, $b, $c, $d);
    }],
    'aggregate.period.by_period' => ['table enum string', 'table', function ($a, $b, $c) {
        return Period::byPeriod($a, $b, $c);
    }],
    'aggregate.age.age_band' => ['int int int', 'string', function ($a, $b, $c) {
        return Age::ageBand($a, $b, $c);
    }],
    'aggregate.age.by_age_band' => ['list:string string int int', 'table', function ($a, $b, $c, $d) {
        return Age::byAgeBand($a, $b, $c, $d);
    }],
    'aggregate.histogram.bins' => ['list:string string', 'table', function ($a, $b) {
        return Histogram::bins($a, $b);
    }],
    'aggregate.histogram.class_of' => ['string string string int', 'list:string', function ($a, $b, $c, $d) {
        return Histogram::classOf($a, $b, $c, $d);
    }],
    'aggregate.cross.crosstab' => ['table string', 'table', function ($a, $b) {
        return Cross::crosstab($a, $b);
    }],
    'aggregate.group.group_by' => ['table string', 'table', function ($a, $b) {
        return Group::groupBy($a, $b);
    }],
];
