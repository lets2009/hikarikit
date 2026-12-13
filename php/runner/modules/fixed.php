<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Fixed\Pad;
use MileageTechno\HikariKit\Fixed\Record;
use MileageTechno\HikariKit\Fixed\Width;

return [
    'fixed.width.byte_length' => ['string enum', 'long', function ($a, $b) {
        return Width::byteLength($a, $b);
    }],
    'fixed.width.fits' => ['string long enum', 'bool', function ($a, $b, $c) {
        return Width::fits($a, $b, $c);
    }],
    'fixed.width.truncate' => ['string long enum', 'string', function ($a, $b, $c) {
        return Width::truncate($a, $b, $c);
    }],
    'fixed.pad.ljust' => ['string long string enum enum', 'string', function ($a, $b, $c, $d, $e) {
        return Pad::ljust($a, $b, $c, $d, $e);
    }],
    'fixed.pad.rjust' => ['string long string enum enum', 'string', function ($a, $b, $c, $d, $e) {
        return Pad::rjust($a, $b, $c, $d, $e);
    }],
    'fixed.pad.zero_pad' => ['long long enum', 'string', function ($a, $b, $c) {
        return Pad::zeroPad($a, $b, $c);
    }],
    'fixed.record.record_length' => ['string', 'long', function ($a) {
        return Record::recordLength($a);
    }],
    'fixed.record.split' => ['string string', 'table', function ($a, $b) {
        return Record::split($a, $b);
    }],
    'fixed.record.split_hex' => ['bytes string', 'table', function ($a, $b) {
        return Record::splitHex($a, $b);
    }],
    'fixed.record.join_hex' => ['string table', 'bytes', function ($a, $b) {
        return Record::joinHex($a, $b);
    }],
    'fixed.record.join' => ['string table', 'string', function ($a, $b) {
        return Record::join($a, $b);
    }],
];
