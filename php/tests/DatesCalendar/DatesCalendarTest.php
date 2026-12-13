<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalendar\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\DatesCalc\Tests\DatesExtVectors;
use MileageTechno\HikariKit\DatesCalendar\CompanyCalendar as K;
use MileageTechno\HikariKit\DatesCalendar\HikariKitCalendarException;
use MileageTechno\HikariKit\DatesCalendar\HolidayList as H;
use PHPUnit\Framework\TestCase;

/** 会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合） */
class DatesCalendarTest extends TestCase
{
    private static function d(string $s): DateTimeImmutable
    {
        return new DateTimeImmutable($s . ' 00:00:00', new DateTimeZone('UTC'));
    }

    public function testAllFunctionsAgainstVectors(): void
    {
        $D = [DatesExtVectors::class, 'dateArg'];
        $fns = [
            'dates.calendar.normalize' => function ($a) { return K::normalize($a); },
            'dates.calendar.is_business_day' => function ($a, $b) use ($D) { return K::isBusinessDay($D($a), $b); },
            'dates.calendar.closed_reason' => function ($a, $b) use ($D) { return K::closedReason($D($a), $b); },
            'dates.calendar.next_business_day' => function ($a, $b) use ($D) { return K::nextBusinessDay($D($a), $b); },
            'dates.calendar.prev_business_day' => function ($a, $b) use ($D) { return K::prevBusinessDay($D($a), $b); },
            'dates.calendar.add_business_days' => function ($a, $b, $c) use ($D) { return K::addBusinessDays($D($a), (int) $b, $c); },
            'dates.calendar.adjust' => function ($a, $b, $c) use ($D) { return K::adjust($D($a), (int) $b, $c); },
            'dates.calendar.count_business_days' => function ($a, $b, $c) use ($D) { return K::countBusinessDays($D($a), $D($b), $c); },
            'dates.calendar.list_business_days' => function ($a, $b, $c) use ($D) { return K::listBusinessDays($D($a), $D($b), $c); },
            'dates.calendar.list_closed_days' => function ($a, $b, $c) use ($D) { return K::listClosedDays($D($a), $D($b), $c); },
            'dates.calendar.business_days_in_month' => function ($a, $b, $c) { return K::businessDaysInMonth((int) $a, (int) $b, $c); },
            'dates.calendar.nth_business_day' => function ($a, $b, $c, $d) { return K::nthBusinessDay((int) $a, (int) $b, (int) $c, $d); },
            'dates.calendar.last_business_day' => function ($a, $b, $c) { return K::lastBusinessDay((int) $a, (int) $b, $c); },
            'dates.calendar.add_business_minutes' => function ($a, $b, $c, $d) { return K::addBusinessMinutes($a, (int) $b, $c, $d); },
            'dates.calendar.business_minutes_between' => function ($a, $b, $c, $d) { return K::businessMinutesBetween($a, $b, $c, $d); },
            'dates.holidays.list_year' => function ($a) { return H::listYear((int) $a); },
            'dates.holidays.list_range' => function ($a, $b) use ($D) { return H::listRange($D($a), $D($b)); },
            'dates.holidays.next_holiday' => function ($a) use ($D) { return [H::nextHoliday($D($a))]; },
        ];
        $this->assertCount(18, $fns);
        $tables = ['dates_ext_calendar_def.tsv', 'dates_ext_calendar_move.tsv', 'dates_ext_calendar_count.tsv',
            'dates_ext_holidays.tsv', 'dates_ext_hours.tsv'];
        $this->assertGreaterThan(1500, DatesExtVectors::check($this, $tables, $fns));
    }

    public function testDefinitionErrorsCarryWhere(): void
    {
        try {
            K::normalize('base=std;yearly=12-29..01-03,13-01');
            $this->fail('誤りになるはず');
        } catch (HikariKitCalendarException $e) {
            $this->assertSame('INVALID', $e->getKind());
            $this->assertSame('yearly:2', $e->getWhere());
        }
        try {
            K::normalize('foo=1');
            $this->fail('誤りになるはず');
        } catch (HikariKitCalendarException $e) {
            $this->assertSame('foo', $e->getWhere());
        }
    }

    public function testDateObjectsInAndOut(): void
    {
        $this->assertSame('2026-12-30', K::addBusinessDays(self::d('2026-12-25'), 3, 'base=std')->format('Y-m-d'));
        $this->assertNull(K::closedReason(self::d('2026-12-10'), 'base=std'));
        $this->assertSame('土曜', K::closedReason(self::d('2026-12-12'), 'base=std'));
        $this->assertSame(['2027-01-01', '元日'], H::nextHoliday(self::d('2026-12-09')));
    }
}
