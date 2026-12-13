<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ratio\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Ratio\Rate;
use MileageTechno\HikariKit\Ratio\Series;
use PHPUnit\Framework\TestCase;

final class RatioTest extends TestCase
{
    public function testRatioFullVectors(): void
    {
        $fns = Wire::functions('ratio');
        $this->assertCount(11, $fns);
        $n = Wire::check($this, ['ratio_rate.tsv', 'ratio_series.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testPercentAndShareFit(): void
    {
        $this->assertSame('33.33', Rate::percent('1', '3', 0, 2, 1));
        $this->assertNull(Rate::percent('1', '0', 0, 2, 1));
        $this->assertSame(['33.34', '33.33', '33.33'], Rate::shareFit(['1', '1', '1'], 2));
    }

    public function testAchievementCapIsOnlyCompared(): void
    {
        $this->assertSame('100.0', Rate::achievement('150', '100', '100', 1, 1));
        // 上限（10^9 % を小数 9 桁にすると 10^18）は 64 ビットに入るが、10^15 % なら入らない。どちらも上限として比べるだけで答えは変わらない
        $this->assertSame('100.000000000', Rate::achievement('999999.999999999', '1000000', '1000000000', 9, 1));
        $this->assertSame('100.000000000', Rate::achievement('999999.999999999', '1000000', '999999999999999', 9, 1));
    }

    public function testMovingAverage(): void
    {
        $this->assertSame(['', '', '2.0', '3.0'], Series::movingAverage(['1', '2', '3', '4'], 3, 0, 1, 1));
    }
}
