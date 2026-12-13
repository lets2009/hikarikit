<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Csv\Cell;
use MileageTechno\HikariKit\Csv\Line;
use MileageTechno\HikariKit\Csv\Sheet;

return [
    'csv.line.quote_field' => ['string enum enum', 'string', function ($a, $b, $c) {
        return Line::quoteField($a, $b, $c);
    }],
    'csv.line.neutralize_formula' => ['string bool', 'string', function ($a, $b) {
        return Line::neutralizeFormula($a, $b);
    }],
    'csv.line.parse_record' => ['string enum', 'table', function ($a, $b) {
        return Line::parseRecord($a, $b);
    }],
    'csv.line.format_record' => ['table enum enum', 'string', function ($a, $b, $c) {
        return Line::formatRecord($a, $b, $c);
    }],
    'csv.sheet.parse' => ['string enum bool', 'table', function ($a, $b, $c) {
        return Sheet::parse($a, $b, $c);
    }],
    'csv.sheet.format' => ['table enum enum enum int', 'string', function ($a, $b, $c, $d, $e) {
        return Sheet::format($a, $b, $c, $d, $e);
    }],
    'csv.sheet.detect_delimiter' => ['string', 'int', function ($a) {
        return Sheet::detectDelimiter($a);
    }],
    'csv.sheet.record_count' => ['string enum', 'long', function ($a, $b) {
        return Sheet::recordCount($a, $b);
    }],
    'csv.sheet.column_counts' => ['string enum', 'list:int', function ($a, $b) {
        return Sheet::columnCounts($a, $b);
    }],
    'csv.sheet.check_columns' => ['string enum long', 'long', function ($a, $b, $c) {
        return Sheet::checkColumns($a, $b, $c);
    }],
    'csv.sheet.get_cell' => ['string enum long long', 'string', function ($a, $b, $c, $d) {
        return Sheet::getCell($a, $b, $c, $d);
    }],
    'csv.cell.column_to_number' => ['string', 'int', function ($a) {
        return Cell::columnToNumber($a);
    }],
    'csv.cell.number_to_column' => ['long', 'string', function ($a) {
        return Cell::numberToColumn($a);
    }],
    'csv.cell.parse_ref' => ['string', 'list:int', function ($a) {
        return Cell::parseRef($a);
    }],
    'csv.cell.format_ref' => ['long long enum', 'string', function ($a, $b, $c) {
        return Cell::formatRef($a, $b, $c);
    }],
    'csv.cell.parse_range' => ['string', 'list:int', function ($a) {
        return Cell::parseRange($a);
    }],
];
