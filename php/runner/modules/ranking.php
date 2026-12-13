<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Ranking\Abc;
use MileageTechno\HikariKit\Ranking\Rank;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _ranking() */
return [
    'ranking.rank.rank' => ['list:string enum enum', 'list:string', function ($a, $b, $c) {
        return Rank::rank($a, $b, $c);
    }],
    'ranking.rank.rank_table' => ['table enum enum', 'table', function ($a, $b, $c) {
        return Rank::rankTable($a, $b, $c);
    }],
    'ranking.rank.top_n' => ['table int enum bool', 'table', function ($a, $b, $c, $d) {
        return Rank::topN($a, $b, $c, $d);
    }],
    'ranking.rank.percent_rank' => ['list:string string int enum', 'string', function ($a, $b, $c, $d) {
        return Rank::percentRank($a, $b, $c, $d);
    }],
    'ranking.rank.deviation_score' => ['list:string int enum', 'list:string', function ($a, $b, $c) {
        return Rank::deviationScore($a, $b, $c);
    }],
    'ranking.abc.classify' => ['table string', 'table', function ($a, $b) {
        return Abc::classify($a, $b);
    }],
    'ranking.abc.summary' => ['table int enum', 'table', function ($a, $b, $c) {
        return Abc::summary($a, $b, $c);
    }],
    'ranking.abc.pareto_count' => ['list:string string', 'int', function ($a, $b) {
        return Abc::paretoCount($a, $b);
    }],
];
