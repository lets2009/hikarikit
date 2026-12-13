<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\Holidays;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use PHPUnit\Framework\TestCase;

class HolidaysTest extends TestCase
{
    public function test内閣府の表と全日一致する(): void
    {
        $expect = [];
        $maxYear = 0;
        foreach (Vectors::read('holidays.csv') as $r) {
            $expect[$r[0]] = $r[1];
            $maxYear = max($maxYear, (int) substr($r[0], 0, 4));
        }
        $ng = [];
        $days = 0;
        $utc = new DateTimeZone('UTC');
        $d = new DateTimeImmutable(Holidays::MIN_YEAR . '-01-01', $utc);
        while ((int) $d->format('Y') <= $maxYear) {
            $key = $d->format('Y-m-d');
            $e = isset($expect[$key]) ? $expect[$key] : null;
            $g = Holidays::nameOf($d);
            if ($e !== $g) {
                $ng[] = "$key 期待=" . var_export($e, true) . ' 結果=' . var_export($g, true);
            }
            if (Holidays::isHoliday($d) !== ($e !== null)) {
                $ng[] = "$key isHoliday";
            }
            $days++;
            $d = $d->modify('+1 day');
        }
        $this->assertSame([], array_slice($ng, 0, 20), implode("\n", array_slice($ng, 0, 20)));
        $this->assertGreaterThan(26000, $days);
        $this->assertGreaterThan(1000, count($expect));
    }

    public function test範囲外はRANGE(): void
    {
        try {
            Holidays::nameOf(Vectors::date('1954-12-31'));
            $this->fail('例外が出るはず');
        } catch (HikariKitDateException $e) {
            $this->assertSame('RANGE', $e->getKind());
        }
        $this->expectException(HikariKitDateException::class);
        Holidays::isHoliday(Vectors::date('2100-01-01'));
    }

    public function test公表前の年は予測として妥当な数(): void
    {
        for ($y = 2028; $y <= Holidays::MAX_YEAR; $y++) {
            $cnt = 0;
            $d = Vectors::date("$y-01-01");
            while ((int) $d->format('Y') === $y) {
                if (Holidays::isHoliday($d)) {
                    $cnt++;
                }
                $d = $d->modify('+1 day');
            }
            $this->assertTrue($cnt >= 16 && $cnt <= 22, "$y 年 $cnt");
        }
        $this->assertSame('成人の日', Holidays::nameOf(Vectors::date('2028-01-10')));
        $this->assertSame('休日', Holidays::nameOf(Vectors::date('2032-09-21')));
    }

    public function test時刻つきの日付(): void
    {
        $this->assertSame('元日', Holidays::nameOf(new DateTimeImmutable('2026-01-01 23:59:59', new DateTimeZone('Asia/Tokyo'))));
        $this->assertSame('元日', Holidays::nameOf(new \DateTime('2026-01-01 00:00:00', new DateTimeZone('America/New_York'))));
        $this->assertNull(Holidays::nameOf(new DateTimeImmutable('2026-01-02 12:00:00', new DateTimeZone('Pacific/Auckland'))));
    }

    public function test春分秋分は0方向への切り捨て(): void
    {
        $this->assertSame(21, Holidays::vernalEquinox(1955));
        $this->assertSame(20, Holidays::vernalEquinox(2026));
        $this->assertSame(23, Holidays::autumnalEquinox(2026));
    }
}
