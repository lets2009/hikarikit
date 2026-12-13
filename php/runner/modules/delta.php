<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Delta\Diff;

return [
    'delta.diff.added' => ['table table string', 'table', function ($a, $b, $c) {
        return Diff::added($a, $b, $c);
    }],
    'delta.diff.changed_columns' => ['table table string', 'table', function ($a, $b, $c) {
        return Diff::changedColumns($a, $b, $c);
    }],
    'delta.diff.changed_rows' => ['table table string', 'table', function ($a, $b, $c) {
        return Diff::changedRows($a, $b, $c);
    }],
    'delta.diff.deleted' => ['table table string', 'table', function ($a, $b, $c) {
        return Diff::deleted($a, $b, $c);
    }],
    'delta.diff.diff' => ['table table string', 'table', function ($a, $b, $c) {
        return Diff::diff($a, $b, $c);
    }],
    'delta.diff.is_same' => ['table table string', 'bool', function ($a, $b, $c) {
        return Diff::isSame($a, $b, $c);
    }],
    'delta.diff.summary' => ['table table string', 'list:int', function ($a, $b, $c) {
        return Diff::summary($a, $b, $c);
    }],
];
