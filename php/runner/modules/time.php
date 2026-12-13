<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Time\Clock;
use MileageTechno\HikariKit\Time\DateTimeOps;
use MileageTechno\HikariKit\Time\Duration;

return [
    'time.clock.parse' => ['string', 'string', function ($t) {
        return Clock::parse($t);
    }],
    'time.clock.format' => ['string enum', 'string', function ($t, $s) {
        return Clock::format($t, $s);
    }],
    'time.clock.to_minutes' => ['string', 'int', function ($t) {
        return Clock::toMinutes($t);
    }],
    'time.clock.from_minutes' => ['long', 'string', function ($m) {
        return Clock::fromMinutes($m);
    }],
    'time.clock.diff_minutes' => ['string string bool', 'int', function ($a, $b, $o) {
        return Clock::diffMinutes($a, $b, $o);
    }],
    'time.clock.add_minutes' => ['string long', 'string', function ($t, $m) {
        return Clock::addMinutes($t, $m);
    }],
    'time.clock.overlap_minutes' => ['string string string string', 'int', function ($a, $b, $c, $d) {
        return Clock::overlapMinutes($a, $b, $c, $d);
    }],
    'time.duration.parse' => ['string', 'int', function ($t) {
        return Duration::parse($t);
    }],
    'time.duration.format' => ['long enum', 'string', function ($m, $s) {
        return Duration::format($m, $s);
    }],
    'time.duration.to_decimal' => ['long int enum', 'string', function ($m, $d, $r) {
        return Duration::toDecimal($m, $d, $r);
    }],
    'time.duration.from_decimal' => ['string enum', 'int', function ($t, $r) {
        return Duration::fromDecimal($t, $r);
    }],
    'time.duration.hms_to_seconds' => ['string', 'int', function ($t) {
        return Duration::hmsToSeconds($t);
    }],
    'time.duration.seconds_to_hms' => ['long', 'string', function ($s) {
        return Duration::secondsToHms($s);
    }],
    'time.duration.round_minutes' => ['long int enum', 'long', function ($m, $u, $r) {
        return Duration::roundMinutes($m, $u, $r);
    }],
    'time.datetime.add_minutes' => ['string long', 'string', function ($t, $m) {
        return DateTimeOps::addMinutes($t, $m);
    }],
    'time.datetime.diff_minutes' => ['string string', 'long', function ($a, $b) {
        return DateTimeOps::diffMinutes($a, $b);
    }],
];
