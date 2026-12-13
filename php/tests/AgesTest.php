<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\Ages;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use PHPUnit\Framework\TestCase;

class AgesTest extends TestCase
{
    public function test満年齢(): void
    {
        $rows = Vectors::read('age.csv');
        foreach ($rows as $r) {
            $this->assertSame((int) $r[2], Ages::age(Vectors::date($r[0]), Vectors::date($r[1])), "{$r[0]} {$r[1]}");
        }
        $this->assertNotEmpty($rows);
        $this->expectException(HikariKitDateException::class);
        Ages::age(Vectors::date('2026-12-09'), Vectors::date('2026-12-08'));
    }

    public function test入学年(): void
    {
        $rows = Vectors::read('school_entry.csv');
        foreach ($rows as $r) {
            $this->assertSame((int) $r[1], Ages::schoolEntryYear(Vectors::date($r[0])), $r[0]);
        }
        $this->assertNotEmpty($rows);
    }

    public function test時刻つきの日付(): void
    {
        $tz = new DateTimeZone('Asia/Tokyo');
        $birth = new DateTimeImmutable('2000-12-08 23:59:59', $tz);
        $this->assertSame(26, Ages::age($birth, new DateTimeImmutable('2026-12-08 00:00:00', $tz)));
        $this->assertSame(25, Ages::age($birth, new DateTimeImmutable('2026-12-07 23:59:59', $tz)));
    }
}
