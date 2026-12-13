<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Migrate\Convert;
use MileageTechno\HikariKit\Migrate\Value;

return [
    'migrate.convert.apply' => ['table table string', 'table', function ($a, $b, $c) {
        return Convert::apply($a, $b, $c);
    }],
    'migrate.convert.apply_column' => ['table int string list:string string', 'table', function ($a, $b, $c, $d, $e) {
        return Convert::applyColumn($a, $b, $c, $d, $e);
    }],
    'migrate.convert.check_defs' => ['table int', 'int', function ($a, $b) {
        return Convert::checkDefs($a, $b);
    }],
    'migrate.convert.errors' => ['table table string', 'table', function ($a, $b, $c) {
        return Convert::errors($a, $b, $c);
    }],
    'migrate.convert.find_overflow' => ['table table string', 'table', function ($a, $b, $c) {
        return Convert::findOverflow($a, $b, $c);
    }],
    'migrate.convert.kinds' => ['', 'list:string', function () {
        return Convert::kinds();
    }],
    'migrate.convert.value' => ['string string list:string', 'string', function ($a, $b, $c) {
        return Convert::value($a, $b, $c);
    }],
    'migrate.value.fit_decimal' => ['string int int enum', 'string', function ($a, $b, $c, $d) {
        return Value::fitDecimal($a, $b, $c, $d);
    }],
    'migrate.value.fit_int' => ['string int bool', 'string', function ($a, $b, $c) {
        return Value::fitInt($a, $b, $c);
    }],
    'migrate.value.fit_text' => ['string int enum enum', 'string', function ($a, $b, $c, $d) {
        return Value::fitText($a, $b, $c, $d);
    }],
    'migrate.value.is_blank' => ['string', 'bool', function ($a) {
        return Value::isBlank($a);
    }],
    'migrate.value.length' => ['string enum', 'int', function ($a, $b) {
        return Value::length($a, $b);
    }],
    'migrate.value.pad' => ['string int string enum', 'string', function ($a, $b, $c, $d) {
        return Value::pad($a, $b, $c, $d);
    }],
    'migrate.value.parse_bool' => ['string', 'bool', function ($a) {
        return Value::parseBool($a);
    }],
    'migrate.value.parse_number' => ['string enum', 'string', function ($a, $b) {
        return Value::parseNumber($a, $b);
    }],
    'migrate.value.set_scale' => ['string int enum', 'string', function ($a, $b, $c) {
        return Value::setScale($a, $b, $c);
    }],
    'migrate.value.split_part' => ['string string int', 'string', function ($a, $b, $c) {
        return Value::splitPart($a, $b, $c);
    }],
    'migrate.value.substr' => ['string int int', 'string', function ($a, $b, $c) {
        return Value::substr($a, $b, $c);
    }],
];
