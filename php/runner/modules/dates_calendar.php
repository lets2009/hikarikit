<?php

declare(strict_types=1);

use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar as K;
use MileageTechno\HikariKit\DatesCalendar\HolidayList as H;

return [
    'dates.calendar.normalize' => ['string', 'string', function ($c) {
        return K::normalize($c);
    }],
    'dates.calendar.is_business_day' => ['date string', 'bool', function ($d, $c) {
        return K::isBusinessDay($d, $c);
    }],
    'dates.calendar.closed_reason' => ['date string', 'string', function ($d, $c) {
        return K::closedReason($d, $c);
    }],
    'dates.calendar.next_business_day' => ['date string', 'date', function ($d, $c) {
        return K::nextBusinessDay($d, $c);
    }],
    'dates.calendar.prev_business_day' => ['date string', 'date', function ($d, $c) {
        return K::prevBusinessDay($d, $c);
    }],
    'dates.calendar.add_business_days' => ['date int string', 'date', function ($d, $n, $c) {
        return K::addBusinessDays($d, $n, $c);
    }],
    'dates.calendar.adjust' => ['date enum string', 'date', function ($d, $m, $c) {
        return K::adjust($d, $m, $c);
    }],
    'dates.calendar.count_business_days' => ['date date string', 'int', function ($a, $b, $c) {
        return K::countBusinessDays($a, $b, $c);
    }],
    'dates.calendar.list_business_days' => ['date date string', 'list:date', function ($a, $b, $c) {
        return K::listBusinessDays($a, $b, $c);
    }],
    'dates.calendar.list_closed_days' => ['date date string', 'table', function ($a, $b, $c) {
        return K::listClosedDays($a, $b, $c);
    }],
    'dates.calendar.business_days_in_month' => ['int int string', 'int', function ($y, $m, $c) {
        return K::businessDaysInMonth($y, $m, $c);
    }],
    'dates.calendar.nth_business_day' => ['int int int string', 'date', function ($y, $m, $n, $c) {
        return K::nthBusinessDay($y, $m, $n, $c);
    }],
    'dates.calendar.last_business_day' => ['int int string', 'date', function ($y, $m, $c) {
        return K::lastBusinessDay($y, $m, $c);
    }],
    'dates.calendar.add_business_minutes' => ['string int string string', 'string', function ($t, $n, $h, $c) {
        return K::addBusinessMinutes($t, $n, $h, $c);
    }],
    'dates.calendar.business_minutes_between' => ['string string string string', 'int', function ($a, $b, $h, $c) {
        return K::businessMinutesBetween($a, $b, $h, $c);
    }],
    'dates.holidays.list_year' => ['int', 'table', function ($y) {
        return H::listYear($y);
    }],
    'dates.holidays.list_range' => ['date date', 'table', function ($a, $b) {
        return H::listRange($a, $b);
    }],
    'dates.holidays.next_holiday' => ['date', 'table', function ($d) {
        return [H::nextHoliday($d)];
    }],
];
