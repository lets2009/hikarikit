<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Stats\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Stats\Stats;
use PHPUnit\Framework\TestCase;

final class StatsTest extends TestCase
{
    public function testStatsFullVectors(): void
    {
        $fns = Wire::functions('stats');
        $this->assertCount(17, $fns);
        $n = Wire::check($this, ['stats_basic.tsv', 'stats_dispersion.tsv', 'stats_quantile.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testMeanAndStddev(): void
    {
        $v = ['2', '4', '4', '4', '5', '5', '7', '9'];
        $this->assertSame('5.00', Stats::mean($v, 2, 1));
        $this->assertSame('2.00', Stats::stddev($v, 0, 2, 1));
    }

    public function testIntermediateOver64BitsIsFineWhenAnswerFits(): void
    {
        $m = '999999999999999';
        $this->assertSame('7', Stats::sum(array_merge(array_fill(0, 9300, $m), array_fill(0, 9300, '-' . $m), ['7'])));
        $this->assertSame('250000000000.00', Stats::variance(['0', '999999.999999999'], 0, 2, 1));
        try {
            Stats::sum(array_fill(0, 9300, $m));
            $this->fail('!RANGE が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!RANGE', $e->code());
        }
    }

    public function testNoValueIsNull(): void
    {
        $this->assertNull(Stats::min([]));
        $this->assertNull(Stats::mean([], 2, 1));
        $this->assertNull(Stats::mode(['1', '2', '3'], 0));
    }
}
