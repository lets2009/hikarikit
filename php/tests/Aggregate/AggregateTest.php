<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Aggregate\Tests;

use MileageTechno\HikariKit\Aggregate\Age;
use MileageTechno\HikariKit\Aggregate\Histogram;
use MileageTechno\HikariKit\Aggregate\Period;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

final class AggregateTest extends TestCase
{
    public function testAggregateFullVectors(): void
    {
        $fns = Wire::functions('aggregate');
        $this->assertCount(9, $fns);
        $n = Wire::check($this, ['aggregate_age.tsv', 'aggregate_cross.tsv', 'aggregate_histogram.tsv', 'aggregate_period.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testPeriodNames(): void
    {
        $this->assertSame('2026-Q3', Period::periodOf('2026-10-20', 3, 'start=4'));
        $this->assertSame('2026-12', Period::periodOf('2026-12-20', 7, 'closing=20'));
        $this->assertSame('2027-01', Period::periodOf('2026-12-21', 7, 'closing=20'));
        $this->assertSame('2026-12', Period::periodOf('2026-12-21', 7, 'closing=20;naming=1'));
    }

    public function testAgeBandAndHistogram(): void
    {
        $this->assertSame('35-39', Age::ageBand(37, 5, 65));
        $this->assertSame('65+', Age::ageBand(70, 5, 65));
        $this->assertSame([['0', '10', '2'], ['10', '20', '2'], ['20', '30', '1']], Histogram::bins(['1', '5', '11', '12', '25'], 'width=10'));
    }

    public function testFiscalMonthSpecError(): void
    {
        try {
            Period::periodOf('2026-12-20', 7, 'closing=29;naming=1');
            $this->fail('!INVALID@naming が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@naming', $e->code());
        }
    }
}
