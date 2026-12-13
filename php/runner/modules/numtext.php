<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Numtext\Fixed;
use MileageTechno\HikariKit\Numtext\Format;
use MileageTechno\HikariKit\Numtext\Kanji;
use MileageTechno\HikariKit\Numtext\Parse;

return [
    'numtext.parse.amount' => ['string enum', 'long', function ($t, $m) {
        return Parse::amount($t, $m);
    }],
    'numtext.parse.fixed' => ['string int enum', 'long', function ($t, $s, $m) {
        return Parse::fixed($t, $s, $m);
    }],
    'numtext.kanji.parse' => ['string', 'long', function ($t) {
        return Kanji::parse($t);
    }],
    'numtext.kanji.to_positional' => ['long', 'string', function ($n) {
        return Kanji::toPositional($n);
    }],
    'numtext.format.fixed' => ['long int bool', 'string', function ($v, $s, $c) {
        return Format::fixed($v, $s, $c);
    }],
    'numtext.format.negative' => ['long enum', 'string', function ($a, $s) {
        return Format::negative($a, $s);
    }],
    'numtext.format.man_oku' => ['long enum', 'string', function ($a, $s) {
        return Format::manOku($a, $s);
    }],
    'numtext.format.to_unit' => ['long enum int enum', 'long', function ($a, $u, $s, $m) {
        return Format::toUnit($a, $u, $s, $m);
    }],
    'numtext.format.from_unit' => ['long int enum enum', 'long', function ($v, $s, $u, $m) {
        return Format::fromUnit($v, $s, $u, $m);
    }],
    'numtext.fixed.rescale' => ['long int int enum', 'long', function ($v, $f, $t, $m) {
        return Fixed::rescale($v, $f, $t, $m);
    }],
];
