<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Validate\RuleCheck as R;
use MileageTechno\HikariKit\Validate\TableCheck as T;
use MileageTechno\HikariKit\Validate\ValueCheck as V;

return [
    'validate.rule.check_rules' => ['table', 'int', function ($a) {
        return R::checkRules($a);
    }],
    'validate.rule.check_value' => ['string string list:string', 'int', function ($a, $b, $c) {
        return R::checkValue($a, $b, $c);
    }],
    'validate.rule.reasons' => ['', 'table', function () {
        return R::reasons();
    }],
    'validate.table.check' => ['table table string', 'table', function ($a, $b, $c) {
        return T::check($a, $b, $c);
    }],
    'validate.table.check_ref' => ['table list:string table list:string string', 'table', function ($a, $b, $c, $d, $e) {
        return T::checkRef($a, $b, $c, $d, $e);
    }],
    'validate.table.check_rows' => ['table table string', 'table', function ($a, $b, $c) {
        return T::checkRows($a, $b, $c);
    }],
    'validate.table.check_sum' => ['table table string', 'table', function ($a, $b, $c) {
        return T::checkSum($a, $b, $c);
    }],
    'validate.table.find_duplicates' => ['table list:string string', 'table', function ($a, $b, $c) {
        return T::findDuplicates($a, $b, $c);
    }],
    'validate.table.summary' => ['table', 'table', function ($a) {
        return T::summary($a);
    }],
    'validate.value.compare_decimal' => ['string string', 'int', function ($a, $b) {
        return V::compareDecimal($a, $b);
    }],
    'validate.value.is_charset' => ['string int', 'bool', function ($a, $b) {
        return V::isCharset($a, $b);
    }],
    'validate.value.is_date' => ['string enum', 'bool', function ($a, $b) {
        return V::isDate($a, $b);
    }],
    'validate.value.is_decimal' => ['string int int', 'bool', function ($a, $b, $c) {
        return V::isDecimal($a, $b, $c);
    }],
    'validate.value.is_email' => ['string enum', 'bool', function ($a, $b) {
        return V::isEmail($a, $b);
    }],
    'validate.value.is_integer' => ['string', 'bool', function ($a) {
        return V::isInteger($a);
    }],
    'validate.value.is_postal' => ['string enum', 'bool', function ($a, $b) {
        return V::isPostal($a, $b);
    }],
    'validate.value.is_time' => ['string enum', 'bool', function ($a, $b) {
        return V::isTime($a, $b);
    }],
    'validate.value.is_year_month' => ['string', 'bool', function ($a) {
        return V::isYearMonth($a);
    }],
    'validate.value.matches_mask' => ['string string', 'bool', function ($a, $b) {
        return V::matchesMask($a, $b);
    }],
];
