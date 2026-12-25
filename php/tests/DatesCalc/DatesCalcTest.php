<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalc\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\DatesCalc\DateCalc as C;
use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;
use PHPUnit\Framework\TestCase;

/** 日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合） */
class DatesCalcTest extends TestCase
{
    private static function d(string $s): DateTimeImmutable
    {
        return new DateTimeImmutable($s . ' 00:00:00', new DateTimeZone('UTC'));
    }

    public function testAllFunctionsAgainstVectors(): void
    {
        $D = [DatesExtVectors::class, 'dateArg'];
        $fns = [
            'dates.calc.weekday' => function ($a, $b) use ($D) { return C::weekday($D($a), (int) $b); },
            'dates.calc.weekday_name' => function ($a, $b) use ($D) { return C::weekdayName($D($a), (int) $b); },
            'dates.calc.is_weekend' => function ($a) use ($D) { return C::isWeekend($D($a)); },
            'dates.calc.next_weekday' => function ($a, $b, $c) use ($D) { return C::nextWeekday($D($a), (int) $b, $c === 'true'); },
            'dates.calc.prev_weekday' => function ($a, $b, $c) use ($D) { return C::prevWeekday($D($a), (int) $b, $c === 'true'); },
            'dates.calc.nth_weekday' => function ($a, $b, $c, $d) { return C::nthWeekday((int) $a, (int) $b, (int) $c, (int) $d); },
            'dates.calc.add_days' => function ($a, $b) use ($D) { return C::addDays($D($a), (int) $b); },
            'dates.calc.add_weeks' => function ($a, $b) use ($D) { return C::addWeeks($D($a), (int) $b); },
            'dates.calc.add_months' => function ($a, $b, $c) use ($D) { return C::addMonths($D($a), (int) $b, (int) $c); },
            'dates.calc.add_years' => function ($a, $b, $c) use ($D) { return C::addYears($D($a), (int) $b, (int) $c); },
            'dates.calc.add_ymd' => function ($a, $b, $c, $d, $e) use ($D) {
                return C::addYmd($D($a), (int) $b, (int) $c, (int) $d, (int) $e);
            },
            'dates.calc.diff_days' => function ($a, $b) use ($D) { return C::diffDays($D($a), $D($b)); },
            'dates.calc.diff_weeks' => function ($a, $b) use ($D) { return C::diffWeeks($D($a), $D($b)); },
            'dates.calc.diff_months' => function ($a, $b) use ($D) { return C::diffMonths($D($a), $D($b)); },
            'dates.calc.diff_years' => function ($a, $b) use ($D) { return C::diffYears($D($a), $D($b)); },
            'dates.calc.diff_ymd' => function ($a, $b) use ($D) { return C::diffYmd($D($a), $D($b)); },
            'dates.calc.first_of_month' => function ($a) use ($D) { return C::firstOfMonth($D($a)); },
            'dates.calc.end_of_month' => function ($a) use ($D) { return C::endOfMonth($D($a)); },
            'dates.calc.days_in_month' => function ($a, $b) { return C::daysInMonth((int) $a, (int) $b); },
            'dates.calc.is_leap_year' => function ($a) { return C::isLeapYear((int) $a); },
            'dates.calc.day_of_year' => function ($a) use ($D) { return C::dayOfYear($D($a)); },
            'dates.calc.add_year_month' => function ($a, $b) { return C::addYearMonth($a, (int) $b); },
            'dates.calc.diff_year_month' => function ($a, $b) { return C::diffYearMonth($a, $b); },
            'dates.calc.list_year_months' => function ($a, $b) { return C::listYearMonths($a, $b); },
            'dates.calc.week_start' => function ($a, $b) use ($D) { return C::weekStart($D($a), (int) $b); },
            'dates.calc.week_end' => function ($a, $b) use ($D) { return C::weekEnd($D($a), (int) $b); },
            'dates.calc.iso_week' => function ($a) use ($D) { return C::isoWeek($D($a)); },
            'dates.calc.iso_week_year' => function ($a) use ($D) { return C::isoWeekYear($D($a)); },
            'dates.calc.week_of_month' => function ($a, $b) use ($D) { return C::weekOfMonth($D($a), (int) $b); },
            'dates.calc.fiscal_year' => function ($a, $b) use ($D) { return C::fiscalYear($D($a), (int) $b); },
            'dates.calc.fiscal_year_start' => function ($a, $b) { return C::fiscalYearStart((int) $a, (int) $b); },
            'dates.calc.fiscal_year_end' => function ($a, $b) { return C::fiscalYearEnd((int) $a, (int) $b); },
            'dates.calc.fiscal_quarter' => function ($a, $b) use ($D) { return C::fiscalQuarter($D($a), (int) $b); },
            'dates.calc.quarter_start' => function ($a, $b) use ($D) { return C::quarterStart($D($a), (int) $b); },
            'dates.calc.quarter_end' => function ($a, $b) use ($D) { return C::quarterEnd($D($a), (int) $b); },
            'dates.calc.fiscal_half' => function ($a, $b) use ($D) { return C::fiscalHalf($D($a), (int) $b); },
            'dates.calc.overlaps' => function ($a, $b, $c, $d) use ($D) { return C::overlaps($D($a), $D($b), $D($c), $D($d)); },
            'dates.calc.overlap_days' => function ($a, $b, $c, $d) use ($D) { return C::overlapDays($D($a), $D($b), $D($c), $D($d)); },
            'dates.calc.list_days' => function ($a, $b, $c) use ($D) { return C::listDays($D($a), $D($b), (int) $c); },
            'dates.calc.is_valid_date' => function ($a) { return C::isValidDate($a); },
            'dates.wareki.era_of' => function ($a) use ($D) { return C::eraOf($D($a)); },
            'dates.wareki.era_year' => function ($a) use ($D) { return C::eraYear($D($a)); },
            'dates.wareki.eras' => function () { return C::eras(); },
            'dates.wareki.to_seireki' => function ($a, $b) { return C::toSeireki($a, (int) $b); },
            'dates.wareki.year_from_code' => function ($a, $b) { return C::yearFromCode($a, (int) $b); },
            'dates.wareki.from_code' => function ($a, $b) { return C::fromCode($a, (int) $b); },
            'dates.wareki.to_code' => function ($a, $b) use ($D) { return C::toCode($D($a), (int) $b); },
            'dates.wareki.code_to_ymd' => function ($a, $b) { return C::codeToYmd($a, (int) $b); },
            'dates.wareki.ymd_to_code' => function ($a, $b) { return C::ymdToCode($a, (int) $b); },
            'dates.wareki.format_with_rule' => function ($a, $b, $c) use ($D) { return C::formatWithRule($D($a), (int) $b, (int) $c); },
            'dates.calc.eto_of_year' => function ($a) { return C::etoOfYear((int) $a); },
            'dates.calc.eto_of_day' => function ($a) use ($D) { return C::etoOfDay($D($a)); },
            'dates.ages.school_grade' => function ($a, $b) use ($D) { return C::schoolGrade($D($a), $D($b)); },
        ];
        $this->assertCount(53, $fns);
        $tables = [];
        foreach (['weekday', 'add', 'diff', 'month', 'week', 'fiscal', 'period', 'era'] as $n) {
            $tables[] = 'dates_ext_calc_' . $n . '.tsv';
        }
        $this->assertGreaterThan(3000, DatesExtVectors::check($this, $tables, $fns));
    }

    private function kind(callable $f): string
    {
        try {
            $f();
        } catch (HikariKitCalcException $e) {
            return $e->getKind();
        }
        return 'OK';
    }

    public function testDateObjectsInAndOut(): void
    {
        $r = C::addMonths(self::d('2026-01-31'), 1);
        $this->assertSame('2026-02-28', $r->format('Y-m-d'));
        $this->assertSame('2026-03-03', C::addMonths(self::d('2026-01-31'), 1, C::END_OVERFLOW)->format('Y-m-d'));
        $this->assertSame([1, 1, 1], C::diffYmd(self::d('2026-01-31'), self::d('2027-03-01')));
        // 時刻・タイムゾーンは見ない（その日付の年月日だけ）
        $this->assertSame('令和', C::eraOf(new DateTimeImmutable('2026-12-10 23:59:59', new DateTimeZone('Asia/Tokyo'))));
        $this->assertSame('0001-01-01', C::addDays(self::d('0001-01-02'), -1)->format('Y-m-d'));
        $this->assertSame('9999-12-31', C::addDays(self::d('9999-12-30'), 1)->format('Y-m-d'));
    }

    public function testRangeAndErrorKinds(): void
    {
        $this->assertSame('RANGE', $this->kind(function () {
            C::addDays(self::d('9999-12-31'), 1);
        }));
        $this->assertSame('INVALID', $this->kind(function () {
            C::nthWeekday(2026, 2, 5, 1);
        }));
        $this->assertSame('RANGE', $this->kind(function () {
            C::eraOf(self::d('1872-12-31'));
        }));
        $this->assertSame('RANGE', $this->kind(function () {
            C::addDays(self::d('2026-01-01'), PHP_INT_MAX);
        }));
    }

    public function testListLimit(): void
    {
        $this->assertCount(3653, C::listDays(self::d('2026-01-01'), self::d('2036-01-01'), 127));
        $this->assertSame('RANGE', $this->kind(function () {
            C::listDays(self::d('2000-01-01'), self::d('2020-01-01'), 127);
        }));
    }
}
