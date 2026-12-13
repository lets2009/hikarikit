<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Dates\Adjust;
use MileageTechno\HikariKit\Dates\Ages;
use MileageTechno\HikariKit\Dates\BusinessCalendar;
use MileageTechno\HikariKit\Dates\Holidays;
use MileageTechno\HikariKit\Dates\Wareki;
use HikariKitRunner\Values;

$cal = function (int $flags, array $closed): BusinessCalendar {
    return BusinessCalendar::of($flags)->withClosedDays($closed);
};
$adjust = function (int $code): int {
    return Adjust::ofCode($code);
};

return [
    'dates.wareki.format' => ['date enum', 'string', function ($d, $s) {
        return Wareki::format($d, Values::enumOf($s, [0, 1, 2, 3]));
    }],
    'dates.wareki.parse' => ['string', 'date', function ($t) {
        return Wareki::parse($t);
    }],
    'dates.holidays.name_of' => ['date', 'string', function ($d) {
        return Holidays::nameOf($d);
    }],
    'dates.holidays.is_holiday' => ['date', 'bool', function ($d) {
        return Holidays::isHoliday($d);
    }],
    'dates.business_calendar.is_business_day' => ['date int list:date', 'bool', function ($d, $f, $c) use ($cal) {
        return $cal($f, $c)->isBusinessDay($d);
    }],
    'dates.business_calendar.add_business_days' => ['date int int list:date', 'date', function ($d, $n, $f, $c) use ($cal) {
        return $cal($f, $c)->addBusinessDays($d, $n);
    }],
    'dates.business_calendar.adjust' => ['date enum int list:date', 'date', function ($d, $m, $f, $c) use ($cal, $adjust) {
        return $cal($f, $c)->adjust($d, $adjust($m));
    }],
    'dates.business_calendar.count_business_days' => ['date date int list:date', 'int', function ($a, $b, $f, $c) use ($cal) {
        return $cal($f, $c)->countBusinessDays($a, $b);
    }],
    'dates.business_calendar.payment_date' => ['date int int int enum int list:date', 'date',
        function ($d, $cl, $ma, $pd, $m, $f, $c) use ($cal, $adjust) {
            return $cal($f, $c)->paymentDate($d, $cl, $ma, $pd, $adjust($m));
        }],
    'dates.business_calendar.nth_business_day_of_month' => ['int int int int list:date', 'date', function ($y, $m, $n, $f, $c) use ($cal) {
        return $cal($f, $c)->nthBusinessDayOfMonth($y, $m, $n);
    }],
    'dates.ages.age' => ['date date', 'int', function ($b, $o) {
        return Ages::age($b, $o);
    }],
    'dates.ages.school_entry_year' => ['date', 'int', function ($b) {
        return Ages::schoolEntryYear($b);
    }],
];
