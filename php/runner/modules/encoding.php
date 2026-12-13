<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Encoding\Bom;
use MileageTechno\HikariKit\Encoding\Convert;
use MileageTechno\HikariKit\Encoding\Cp932;
use MileageTechno\HikariKit\Encoding\Custom;
use MileageTechno\HikariKit\Encoding\Ebcdic;
use MileageTechno\HikariKit\Encoding\Utf16;
use MileageTechno\HikariKit\Encoding\Utf8;

return [
    'encoding.convert.apply_replace_table' => ['string string', 'string', function ($a, $b) {
        return Convert::applyReplaceTable($a, $b);
    }],
    'encoding.utf8.encode' => ['string', 'bytes', function ($a) {
        return Utf8::encode($a);
    }],
    'encoding.utf8.decode' => ['bytes', 'string', function ($a) {
        return Utf8::decode($a);
    }],
    'encoding.utf8.is_valid' => ['bytes', 'bool', function ($a) {
        return Utf8::isValid($a);
    }],
    'encoding.utf16.encode' => ['string enum bool', 'bytes', function ($a, $b, $c) {
        return Utf16::encode($a, $b, $c);
    }],
    'encoding.utf16.decode' => ['bytes enum', 'string', function ($a, $b) {
        return Utf16::decode($a, $b);
    }],
    'encoding.bom.detect' => ['bytes', 'string', function ($a) {
        return Bom::detect($a);
    }],
    'encoding.bom.strip' => ['bytes', 'bytes', function ($a) {
        return Bom::strip($a);
    }],
    'encoding.cp932.encode' => ['string enum string', 'bytes', function ($a, $b, $c) {
        return Cp932::encode($a, $b, $c);
    }],
    'encoding.cp932.find_unconvertible' => ['string string', 'long', function ($a, $b) {
        return Cp932::findUnconvertible($a, $b);
    }],
    'encoding.cp932.decode' => ['bytes enum', 'string', function ($a, $b) {
        return Cp932::decode($a, $b);
    }],
    'encoding.ebcdic.encode' => ['string enum enum', 'bytes', function ($a, $b, $c) {
        return Ebcdic::encode($a, $b, $c);
    }],
    'encoding.ebcdic.decode' => ['bytes enum enum', 'string', function ($a, $b, $c) {
        return Ebcdic::decode($a, $b, $c);
    }],
    'encoding.ebcdic.find_unconvertible' => ['string enum', 'long', function ($a, $b) {
        return Ebcdic::findUnconvertible($a, $b);
    }],
    'encoding.ebcdic.is_valid' => ['bytes enum', 'bool', function ($a, $b) {
        return Ebcdic::isValid($a, $b);
    }],
    'encoding.custom.check_table' => ['string', 'long', function ($a) {
        return Custom::checkTable($a);
    }],
    'encoding.custom.encode' => ['string string enum', 'bytes', function ($a, $b, $c) {
        return Custom::encode($a, $b, $c);
    }],
    'encoding.custom.decode' => ['bytes string enum', 'string', function ($a, $b, $c) {
        return Custom::decode($a, $b, $c);
    }],
];
