<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Money\InvoiceLine;
use MileageTechno\HikariKit\Money\KanjiNumbers;
use MileageTechno\HikariKit\Money\Rounding;
use MileageTechno\HikariKit\Money\Tax;
use HikariKitRunner\ProtocolError;
use HikariKitRunner\Values;

$mode = function (int $code): int {
    return Rounding::ofCode(Values::enumOf($code, [0, 1, 2, 3]));
};

return [
    'money.tax.round' => ['long long enum', 'long', function ($n, $d, $m) use ($mode) {
        return Tax::round($n, $d, $mode($m));
    }],
    'money.tax.tax_of_net' => ['long int enum', 'long', function ($n, $r, $m) use ($mode) {
        return Tax::taxOfNet($n, $r, $mode($m));
    }],
    'money.tax.gross_of_net' => ['long int enum', 'long', function ($n, $r, $m) use ($mode) {
        return Tax::grossOfNet($n, $r, $mode($m));
    }],
    'money.tax.tax_in_gross' => ['long int enum', 'long', function ($n, $r, $m) use ($mode) {
        return Tax::taxInGross($n, $r, $mode($m));
    }],
    'money.tax.net_of_gross' => ['long int enum', 'long', function ($n, $r, $m) use ($mode) {
        return Tax::netOfGross($n, $r, $mode($m));
    }],
    'money.tax.invoice' => ['table bool enum', 'table', function ($rows, $inclusive, $m) use ($mode) {
        $md = $mode($m);     // 列挙の番号が先（docs/boundary-rules.md の 4）
        $lines = [];
        foreach ($rows as $r) {   // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
            if (count($r) !== 2) {
                throw new ProtocolError('行は 税率|金額 の 2 列です');
            }
            $lines[] = new InvoiceLine(Values::cellInt($r[0]), Values::cellInt($r[1]));
        }
        $out = [];
        foreach (Tax::invoice($lines, $inclusive, $md) as $t) {
            $out[] = [$t->rate(), $t->net(), $t->tax(), $t->gross()];
        }
        return $out;
    }],
    'money.kanji_numbers.to_kanji' => ['long', 'string', function ($n) {
        return KanjiNumbers::toKanji($n);
    }],
    'money.kanji_numbers.to_daiji' => ['long', 'string', function ($n) {
        return KanjiNumbers::toDaiji($n);
    }],
    'money.kanji_numbers.receipt_amount' => ['long', 'string', function ($n) {
        return KanjiNumbers::receiptAmount($n);
    }],
    'money.kanji_numbers.with_commas' => ['long', 'string', function ($n) {
        return KanjiNumbers::withCommas($n);
    }],
];
