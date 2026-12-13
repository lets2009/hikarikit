<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Allocate\Average;
use MileageTechno\HikariKit\Allocate\Price;
use MileageTechno\HikariKit\Allocate\Split;

return [
    'allocate.split.by_ratio' => ['long list:long enum', 'list:long', function ($t, $w, $r) {
        return Split::byRatio($t, $w, $r);
    }],
    'allocate.split.equal' => ['long int enum', 'list:long', function ($t, $n, $r) {
        return Split::equal($t, $n, $r);
    }],
    'allocate.split.discount' => ['list:long long enum', 'list:long', function ($a, $d, $r) {
        return Split::discount($a, $d, $r);
    }],
    'allocate.split.tax_to_lines' => ['list:long int enum enum', 'table', function ($n, $rate, $m, $r) {
        return Split::taxToLines($n, $rate, $m, $r);
    }],
    'allocate.price.line_total' => ['string string enum', 'long', function ($p, $q, $m) {
        return Price::lineTotal($p, $q, $m);
    }],
    'allocate.price.apply_rate' => ['long string enum', 'long', function ($a, $r, $m) {
        return Price::applyRate($a, $r, $m);
    }],
    'allocate.price.discount' => ['long enum string enum', 'long', function ($a, $k, $v, $m) {
        return Price::discount($a, $k, $v, $m);
    }],
    'allocate.price.margin_to_markup' => ['string int enum', 'string', function ($x, $s, $m) {
        return Price::marginToMarkup($x, $s, $m);
    }],
    'allocate.price.markup_to_margin' => ['string int enum', 'string', function ($x, $s, $m) {
        return Price::markupToMargin($x, $s, $m);
    }],
    'allocate.price.price_from_cost' => ['long enum string enum', 'long', function ($c, $k, $p, $m) {
        return Price::priceFromCost($c, $k, $p, $m);
    }],
    'allocate.average.weighted' => ['list:string list:string int enum', 'string', function ($p, $q, $s, $m) {
        return Average::weighted($p, $q, $s, $m);
    }],
    'allocate.average.moving' => ['table int enum', 'table', function ($r, $s, $m) {
        return Average::moving($r, $s, $m);
    }],
    'allocate.average.total' => ['table string int enum', 'list:string', function ($r, $i, $s, $m) {
        return Average::total($r, $i, $s, $m);
    }],
];
