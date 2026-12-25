<?php

declare(strict_types=1);

use MileageTechno\HikariKit\DatesCalc\DateCalc as C;

return [
    'dates.calc.weekday' => ['date enum', 'int', function ($d, $s) {
        return C::weekday($d, $s);
    }],
    'dates.calc.weekday_name' => ['date enum', 'string', function ($d, $s) {
        return C::weekdayName($d, $s);
    }],
    'dates.calc.is_weekend' => ['date', 'bool', function ($d) {
        return C::isWeekend($d);
    }],
    'dates.calc.next_weekday' => ['date enum bool', 'date', function ($d, $w, $i) {
        return C::nextWeekday($d, $w, $i);
    }],
    'dates.calc.prev_weekday' => ['date enum bool', 'date', function ($d, $w, $i) {
        return C::prevWeekday($d, $w, $i);
    }],
    'dates.calc.nth_weekday' => ['int int int enum', 'date', function ($y, $m, $n, $w) {
        return C::nthWeekday($y, $m, $n, $w);
    }],
    'dates.calc.add_days' => ['date int', 'date', function ($d, $n) {
        return C::addDays($d, $n);
    }],
    'dates.calc.add_weeks' => ['date int', 'date', function ($d, $n) {
        return C::addWeeks($d, $n);
    }],
    'dates.calc.add_months' => ['date int enum', 'date', function ($d, $n, $m) {
        return C::addMonths($d, $n, $m);
    }],
    'dates.calc.add_years' => ['date int enum', 'date', function ($d, $n, $m) {
        return C::addYears($d, $n, $m);
    }],
    'dates.calc.add_ymd' => ['date int int int enum', 'date', function ($d, $y, $m, $dd, $e) {
        return C::addYmd($d, $y, $m, $dd, $e);
    }],
    'dates.calc.diff_days' => ['date date', 'int', function ($a, $b) {
        return C::diffDays($a, $b);
    }],
    'dates.calc.diff_weeks' => ['date date', 'int', function ($a, $b) {
        return C::diffWeeks($a, $b);
    }],
    'dates.calc.diff_months' => ['date date', 'int', function ($a, $b) {
        return C::diffMonths($a, $b);
    }],
    'dates.calc.diff_years' => ['date date', 'int', function ($a, $b) {
        return C::diffYears($a, $b);
    }],
    'dates.calc.diff_ymd' => ['date date', 'list:int', function ($a, $b) {
        return C::diffYmd($a, $b);
    }],
    'dates.calc.first_of_month' => ['date', 'date', function ($d) {
        return C::firstOfMonth($d);
    }],
    'dates.calc.end_of_month' => ['date', 'date', function ($d) {
        return C::endOfMonth($d);
    }],
    'dates.calc.days_in_month' => ['int int', 'int', function ($y, $m) {
        return C::daysInMonth($y, $m);
    }],
    'dates.calc.is_leap_year' => ['int', 'bool', function ($y) {
        return C::isLeapYear($y);
    }],
    'dates.calc.day_of_year' => ['date', 'int', function ($d) {
        return C::dayOfYear($d);
    }],
    'dates.calc.add_year_month' => ['string int', 'string', function ($ym, $n) {
        return C::addYearMonth($ym, $n);
    }],
    'dates.calc.diff_year_month' => ['string string', 'int', function ($a, $b) {
        return C::diffYearMonth($a, $b);
    }],
    'dates.calc.list_year_months' => ['string string', 'list:string', function ($a, $b) {
        return C::listYearMonths($a, $b);
    }],
    'dates.calc.week_start' => ['date enum', 'date', function ($d, $s) {
        return C::weekStart($d, $s);
    }],
    'dates.calc.week_end' => ['date enum', 'date', function ($d, $s) {
        return C::weekEnd($d, $s);
    }],
    'dates.calc.iso_week' => ['date', 'int', function ($d) {
        return C::isoWeek($d);
    }],
    'dates.calc.iso_week_year' => ['date', 'int', function ($d) {
        return C::isoWeekYear($d);
    }],
    'dates.calc.week_of_month' => ['date enum', 'int', function ($d, $s) {
        return C::weekOfMonth($d, $s);
    }],
    'dates.calc.fiscal_year' => ['date int', 'int', function ($d, $s) {
        return C::fiscalYear($d, $s);
    }],
    'dates.calc.fiscal_year_start' => ['int int', 'date', function ($y, $s) {
        return C::fiscalYearStart($y, $s);
    }],
    'dates.calc.fiscal_year_end' => ['int int', 'date', function ($y, $s) {
        return C::fiscalYearEnd($y, $s);
    }],
    'dates.calc.fiscal_quarter' => ['date int', 'int', function ($d, $s) {
        return C::fiscalQuarter($d, $s);
    }],
    'dates.calc.quarter_start' => ['date int', 'date', function ($d, $s) {
        return C::quarterStart($d, $s);
    }],
    'dates.calc.quarter_end' => ['date int', 'date', function ($d, $s) {
        return C::quarterEnd($d, $s);
    }],
    'dates.calc.fiscal_half' => ['date int', 'int', function ($d, $s) {
        return C::fiscalHalf($d, $s);
    }],
    'dates.calc.overlaps' => ['date date date date', 'bool', function ($a, $b, $c, $d) {
        return C::overlaps($a, $b, $c, $d);
    }],
    'dates.calc.overlap_days' => ['date date date date', 'int', function ($a, $b, $c, $d) {
        return C::overlapDays($a, $b, $c, $d);
    }],
    'dates.calc.list_days' => ['date date int', 'list:date', function ($a, $b, $w) {
        return C::listDays($a, $b, $w);
    }],
    'dates.calc.is_valid_date' => ['string', 'bool', function ($t) {
        return C::isValidDate($t);
    }],
    'dates.wareki.era_of' => ['date', 'string', function ($d) {
        return C::eraOf($d);
    }],
    'dates.wareki.era_year' => ['date', 'int', function ($d) {
        return C::eraYear($d);
    }],
    'dates.wareki.eras' => ['', 'table', function () {
        return C::eras();
    }],
    'dates.wareki.to_seireki' => ['string int', 'int', function ($e, $y) {
        return C::toSeireki($e, $y);
    }],
    'dates.wareki.year_from_code' => ['string enum', 'int', function ($t, $r) {
        return C::yearFromCode($t, $r);
    }],
    'dates.wareki.from_code' => ['string enum', 'date', function ($t, $r) {
        return C::fromCode($t, $r);
    }],
    'dates.wareki.to_code' => ['date enum', 'string', function ($d, $r) {
        return C::toCode($d, $r);
    }],
    'dates.wareki.code_to_ymd' => ['string enum', 'string', function ($t, $r) {
        return C::codeToYmd($t, $r);
    }],
    'dates.wareki.ymd_to_code' => ['string enum', 'string', function ($t, $r) {
        return C::ymdToCode($t, $r);
    }],
    'dates.wareki.format_with_rule' => ['date enum enum', 'string', function ($d, $s, $r) {
        return C::formatWithRule($d, $s, $r);
    }],
    'dates.calc.eto_of_year' => ['int', 'string', function ($y) {
        return C::etoOfYear($y);
    }],
    'dates.calc.eto_of_day' => ['date', 'string', function ($d) {
        return C::etoOfDay($d);
    }],
    'dates.ages.school_grade' => ['date date', 'int', function ($b, $o) {
        return C::schoolGrade($b, $o);
    }],
];
