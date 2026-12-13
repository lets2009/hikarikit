<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Report\Format;
use MileageTechno\HikariKit\Report\LineBreak;
use MileageTechno\HikariKit\Report\Page;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _report() */
return [
    'report.break.insert_totals' => ['table string', 'table', function ($a, $b) {
        return LineBreak::insertTotals($a, $b);
    }],
    'report.break.break_levels' => ['table string', 'list:int', function ($a, $b) {
        return LineBreak::breakLevels($a, $b);
    }],
    'report.break.running_total' => ['table string', 'list:string', function ($a, $b) {
        return LineBreak::runningTotal($a, $b);
    }],
    'report.page.breaks' => ['list:string int string', 'list:int', function ($a, $b, $c) {
        return Page::breaks($a, $b, $c);
    }],
    'report.page.numbers' => ['list:string int string', 'list:int', function ($a, $b, $c) {
        return Page::numbers($a, $b, $c);
    }],
    'report.page.carry' => ['list:string list:int', 'table', function ($a, $b) {
        return Page::carry($a, $b);
    }],
    'report.format.blank_repeats' => ['table string', 'table', function ($a, $b) {
        return Format::blankRepeats($a, $b);
    }],
    'report.format.display_width' => ['string', 'int', function ($a) {
        return Format::displayWidth($a);
    }],
    'report.format.fit' => ['string int enum enum', 'string', function ($a, $b, $c, $d) {
        return Format::fit($a, $b, $c, $d);
    }],
    'report.format.amount' => ['string int enum bool bool', 'string', function ($a, $b, $c, $d, $e) {
        return Format::amount($a, $b, $c, $d, $e);
    }],
];
