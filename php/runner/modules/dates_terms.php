<?php

declare(strict_types=1);

use MileageTechno\HikariKit\DatesTerms\Contract;
use MileageTechno\HikariKit\DatesTerms\Prorate;
use MileageTechno\HikariKit\DatesTerms\Recur;
use MileageTechno\HikariKit\DatesTerms\Terms;

return [
    'dates.terms.parse' => ['string', 'string', function ($t) {
        return Terms::parse($t);
    }],
    'dates.terms.format' => ['string', 'string', function ($t) {
        return Terms::format($t);
    }],
    'dates.terms.closing_date' => ['date long', 'date', function ($d, $c) {
        return Terms::closingDate($d, $c);
    }],
    'dates.terms.closing_period' => ['date long', 'list:date', function ($d, $c) {
        return Terms::closingPeriod($d, $c);
    }],
    'dates.terms.closing_dates' => ['string string int', 'list:date', function ($a, $b, $c) {
        return Terms::closingDates($a, $b, $c);
    }],
    'dates.terms.fiscal_month' => ['date int enum', 'string', function ($d, $c, $n) {
        return Terms::fiscalMonth($d, $c, $n);
    }],
    'dates.terms.fiscal_month_range' => ['string int enum', 'list:date', function ($ym, $c, $n) {
        return Terms::fiscalMonthRange($ym, $c, $n);
    }],
    'dates.terms.payment_date' => ['date string string enum', 'date', function ($d, $t, $c, $a) {
        return Terms::paymentDate($d, $t, $c, $a);
    }],
    'dates.terms.payment_dates' => ['string string string string enum', 'list:date', function ($a, $b, $t, $c, $j) {
        return Terms::paymentDates($a, $b, $t, $c, $j);
    }],
    'dates.terms.bill_due_date' => ['date string string enum', 'date', function ($d, $s, $c, $a) {
        return Terms::billDueDate($d, $s, $c, $a);
    }],
    'dates.terms.contract_end' => ['date string enum', 'date', function ($d, $t, $f) {
        return Contract::contractEnd($d, $t, $f);
    }],
    'dates.terms.warranty_end' => ['date string', 'date', function ($d, $t) {
        return Contract::warrantyEnd($d, $t);
    }],
    'dates.terms.renewal_end' => ['date string int enum', 'date', function ($d, $t, $n, $f) {
        return Contract::renewalEnd($d, $t, $n, $f);
    }],
    'dates.terms.current_term' => ['date string date enum', 'list:date', function ($d, $t, $o, $f) {
        return Contract::currentTerm($d, $t, $o, $f);
    }],
    'dates.terms.notice_deadline' => ['date string enum string enum', 'date', function ($d, $n, $e, $c, $a) {
        return Contract::noticeDeadline($d, $n, $e, $c, $a);
    }],
    'dates.terms.prorate' => ['long date date enum enum', 'long', function ($m, $a, $b, $bs, $r) {
        return Prorate::prorate($m, $a, $b, $bs, $r);
    }],
    'dates.terms.prorate_business' => ['long date date string enum', 'long', function ($m, $a, $b, $c, $r) {
        return Prorate::prorateBusiness($m, $a, $b, $c, $r);
    }],
    'dates.terms.recur_next' => ['string date date int string', 'list:date', function ($r, $a, $f, $n, $c) {
        return Recur::recurNext($r, $a, $f, $n, $c);
    }],
];
