<?php

declare(strict_types=1);

use MileageTechno\HikariKit\ReconcileTotals\Totals as T;

return [
    'reconcile_totals.total.block_hashes' => ['table int string', 'table', function ($a, $b, $c) {
        return T::blockHashes($a, $b, $c);
    }],
    'reconcile_totals.total.column_hash' => ['table int string', 'string', function ($a, $b, $c) {
        return T::columnHash($a, $b, $c);
    }],
    'reconcile_totals.total.column_hash_ordered' => ['table int string', 'string', function ($a, $b, $c) {
        return T::columnHashOrdered($a, $b, $c);
    }],
    'reconcile_totals.total.column_sum' => ['table int string', 'string', function ($a, $b, $c) {
        return T::columnSum($a, $b, $c);
    }],
    'reconcile_totals.total.compare_totals' => ['table table', 'table', function ($a, $b) {
        return T::compareTotals($a, $b);
    }],
    'reconcile_totals.total.control_totals' => ['table string string', 'table', function ($a, $b, $c) {
        return T::controlTotals($a, $b, $c);
    }],
    'reconcile_totals.total.group_totals' => ['table int int string', 'table', function ($a, $b, $c, $d) {
        return T::groupTotals($a, $b, $c, $d);
    }],
    'reconcile_totals.total.row_hash' => ['list:string string', 'string', function ($a, $b) {
        return T::rowHash($a, $b);
    }],
    'reconcile_totals.total.sha256_hex' => ['string', 'string', function ($a) {
        return T::sha256Hex($a);
    }],
    'reconcile_totals.total.table_hash' => ['table string', 'string', function ($a, $b) {
        return T::tableHash($a, $b);
    }],
    'reconcile_totals.total.table_hash_ordered' => ['table string', 'string', function ($a, $b) {
        return T::tableHashOrdered($a, $b);
    }],
    'reconcile_totals.total.unmatched_rows' => ['table table string', 'table', function ($a, $b, $c) {
        return T::unmatchedRows($a, $b, $c);
    }],
];
