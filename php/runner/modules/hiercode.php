<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Hiercode\Hiercode;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _hiercode() */
return [
    'hiercode.code.validate' => ['string string', 'bool', function ($a, $b) {
        return Hiercode::validate($a, $b);
    }],
    'hiercode.code.level' => ['string string', 'int', function ($a, $b) {
        return Hiercode::level($a, $b);
    }],
    'hiercode.code.segments' => ['string string', 'list:string', function ($a, $b) {
        return Hiercode::segments($a, $b);
    }],
    'hiercode.code.join' => ['list:string string', 'string', function ($a, $b) {
        return Hiercode::join($a, $b);
    }],
    'hiercode.code.parent' => ['string string', 'string', function ($a, $b) {
        return Hiercode::parent($a, $b);
    }],
    'hiercode.code.ancestors' => ['string string', 'list:string', function ($a, $b) {
        return Hiercode::ancestors($a, $b);
    }],
    'hiercode.code.is_ancestor' => ['string string string', 'bool', function ($a, $b, $c) {
        return Hiercode::isAncestor($a, $b, $c);
    }],
    'hiercode.code.sort' => ['list:string string', 'list:string', function ($a, $b) {
        return Hiercode::sort($a, $b);
    }],
    'hiercode.code.to_table' => ['list:string string', 'table', function ($a, $b) {
        return Hiercode::toTable($a, $b);
    }],
    'hiercode.code.from_table' => ['table string', 'table', function ($a, $b) {
        return Hiercode::fromTable($a, $b);
    }],
    'hiercode.code.next_sibling' => ['list:string string string enum', 'string', function ($a, $b, $c, $d) {
        return Hiercode::nextSibling($a, $b, $c, $d);
    }],
];
