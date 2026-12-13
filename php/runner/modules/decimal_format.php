<?php

declare(strict_types=1);

use MileageTechno\HikariKit\DecimalFormat\Binary;
use MileageTechno\HikariKit\DecimalFormat\Packed;
use MileageTechno\HikariKit\DecimalFormat\Zoned;

return [
    'decimal_format.packed.encode' => ['long int bool enum enum', 'bytes', function ($v, $d, $s, $p, $o) {
        return Packed::encode($v, $d, $s, $p, $o);
    }],
    'decimal_format.packed.decode' => ['bytes enum bool', 'long', function ($b, $st, $s) {
        return Packed::decode($b, $st, $s);
    }],
    'decimal_format.packed.is_valid' => ['bytes enum bool', 'bool', function ($b, $st, $s) {
        return Packed::isValid($b, $st, $s);
    }],
    'decimal_format.zoned.encode' => ['long int bool enum enum enum', 'bytes', function ($v, $d, $s, $st, $p, $o) {
        return Zoned::encode($v, $d, $s, $st, $p, $o);
    }],
    'decimal_format.zoned.decode' => ['bytes enum bool', 'long', function ($b, $st, $s) {
        return Zoned::decode($b, $st, $s);
    }],
    'decimal_format.zoned.is_valid' => ['bytes enum bool', 'bool', function ($b, $st, $s) {
        return Zoned::isValid($b, $st, $s);
    }],
    'decimal_format.binary.size' => ['int enum', 'int', function ($d, $t) {
        return Binary::size($d, $t);
    }],
    'decimal_format.binary.encode' => ['long int bool enum enum enum', 'bytes', function ($v, $d, $s, $e, $t, $o) {
        return Binary::encode($v, $d, $s, $e, $t, $o);
    }],
    'decimal_format.binary.decode' => ['bytes int bool enum enum bool', 'long', function ($b, $d, $s, $e, $t, $c) {
        return Binary::decode($b, $d, $s, $e, $t, $c);
    }],
];
