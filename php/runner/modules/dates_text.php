<?php

declare(strict_types=1);

use MileageTechno\HikariKit\DatesText\DateText as T;

return [
    'dates.text.parse_date' => ['string', 'date', function ($t) {
        return T::parseDate($t);
    }],
    'dates.text.format_date' => ['date string', 'string', function ($d, $p) {
        return T::formatDate($d, $p);
    }],
    'dates.text.format_range' => ['date date enum', 'string', function ($a, $b, $s) {
        return T::formatRange($a, $b, $s);
    }],
    'dates.text.parse_year_month' => ['string', 'string', function ($t) {
        return T::parseYearMonth($t);
    }],
    'dates.text.format_year_month' => ['string enum', 'string', function ($ym, $s) {
        return T::formatYearMonth($ym, $s);
    }],
];
