<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Codemap\CodeMap;

return [
    'codemap.map.apply' => ['string table string', 'string', function ($a, $b, $c) {
        return CodeMap::apply($a, $b, $c);
    }],
    'codemap.map.apply_all' => ['list:string table string', 'list:string', function ($a, $b, $c) {
        return CodeMap::applyAll($a, $b, $c);
    }],
    'codemap.map.apply_column' => ['table int table string', 'table', function ($a, $b, $c, $d) {
        return CodeMap::applyColumn($a, $b, $c, $d);
    }],
    'codemap.map.check' => ['table string', 'table', function ($a, $b) {
        return CodeMap::check($a, $b);
    }],
    'codemap.map.compose' => ['table table string', 'table', function ($a, $b, $c) {
        return CodeMap::compose($a, $b, $c);
    }],
    'codemap.map.find_cycles' => ['table string', 'table', function ($a, $b) {
        return CodeMap::findCycles($a, $b);
    }],
    'codemap.map.invert' => ['table string', 'table', function ($a, $b) {
        return CodeMap::invert($a, $b);
    }],
    'codemap.map.many_to_one' => ['table string', 'table', function ($a, $b) {
        return CodeMap::manyToOne($a, $b);
    }],
    'codemap.map.normalize_key' => ['string int', 'string', function ($a, $b) {
        return CodeMap::normalizeKey($a, $b);
    }],
    'codemap.map.one_to_many' => ['table string', 'table', function ($a, $b) {
        return CodeMap::oneToMany($a, $b);
    }],
    'codemap.map.unmapped' => ['list:string table string', 'list:string', function ($a, $b, $c) {
        return CodeMap::unmapped($a, $b, $c);
    }],
    'codemap.map.unused' => ['list:string table string', 'list:string', function ($a, $b, $c) {
        return CodeMap::unused($a, $b, $c);
    }],
];
