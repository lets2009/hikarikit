<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\Adjust;
use MileageTechno\HikariKit\Dates\BusinessCalendar;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use PHPUnit\Framework\TestCase;

class BusinessCalendarTest extends TestCase
{
    /** @param string[] $ng */
    private function check(array &$ng, $expect, $got, string $label): void
    {
        if ((string) $expect !== (string) $got) {
            $ng[] = "$label 期待=$expect 結果=$got";
        }
    }

    private function kind(callable $f): string
    {
        try {
            $f();
        } catch (HikariKitDateException $e) {
            return $e->getKind();
        }
        return 'なし';
    }

    /** 答え。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある） */
    private function ev(callable $f)
    {
        try {
            return $f();
        } catch (HikariKitDateException $e) {
            return $e->getKind();
        }
    }

    public function test営業日の判定(): void
    {
        $ng = [];
        $rows = Vectors::read('bd_is.csv');
        foreach ($rows as $r) {
            $got = $this->ev(function () use ($r) {
                return Vectors::calendar($r[1], $r[2])->isBusinessDay(Vectors::date($r[0]));
            });
            $got = is_bool($got) ? ($got ? 1 : 0) : $got;
            $this->check($ng, $r[3], $got, "is {$r[0]} flags={$r[1]}");
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
    }

    public function testn営業日後(): void
    {
        $ng = [];
        $rows = Vectors::read('bd_add.csv');
        foreach ($rows as $r) {
            $got = $this->ev(function () use ($r) {
                return Vectors::calendar($r[2], $r[3])->addBusinessDays(Vectors::date($r[0]), (int) $r[1])->format('Y-m-d');
            });
            $this->check($ng, $r[4], $got, "add {$r[0]} n={$r[1]} flags={$r[2]}");
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
    }

    public function test寄せ(): void
    {
        $ng = [];
        $rows = Vectors::read('bd_adjust.csv');
        foreach ($rows as $r) {
            $got = $this->ev(function () use ($r) {
                return Vectors::calendar($r[2], $r[3])->adjust(Vectors::date($r[0]), Adjust::ofCode((int) $r[1]))->format('Y-m-d');
            });
            $this->check($ng, $r[4], $got, "adjust {$r[0]} mode={$r[1]}");
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
    }

    public function test営業日数(): void
    {
        $ng = [];
        $rows = Vectors::read('bd_count.csv');
        foreach ($rows as $r) {
            $got = $this->ev(function () use ($r) {
                return Vectors::calendar($r[2], $r[3])->countBusinessDays(Vectors::date($r[0]), Vectors::date($r[1]));
            });
            $this->check($ng, $r[4], $got, "count {$r[0]}〜{$r[1]}");
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
    }

    public function test締め日と支払日(): void
    {
        $ng = [];
        $rows = Vectors::read('payment.csv');
        foreach ($rows as $r) {
            $got = $this->ev(function () use ($r) {
                return Vectors::calendar($r[5], $r[6])->paymentDate(
                    Vectors::date($r[0]),
                    (int) $r[1],
                    (int) $r[2],
                    (int) $r[3],
                    Adjust::ofCode((int) $r[4])
                )->format('Y-m-d');
            });
            $this->check($ng, $r[7], $got, 'payment ' . implode(',', $r));
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
    }

    public function test月のn番目の営業日(): void
    {
        $ng = [];
        $rows = Vectors::read('bd_nth.csv');
        foreach ($rows as $r) {
            try {
                $got = Vectors::calendar($r[3], $r[4])
                    ->nthBusinessDayOfMonth((int) $r[0], (int) $r[1], (int) $r[2])->format('Y-m-d');
            } catch (\MileageTechno\HikariKit\Dates\HikariKitDateException $e) {
                $got = $e->getKind();
            }
            $this->check($ng, $r[5], $got, 'nth ' . implode(',', $r));
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertNotEmpty($rows);
        $this->assertSame('2026-12-28', BusinessCalendar::government()->lastBusinessDayOfMonth(2026, 12)->format('Y-m-d'));
        $this->assertSame('2027-01-04', BusinessCalendar::government()->firstBusinessDayOfMonth(2027, 1)->format('Y-m-d'));
    }

    public function testエラー(): void
    {
        $std = BusinessCalendar::standard();
        $this->assertSame('RANGE', $this->kind(function () use ($std) {
            $std->isBusinessDay(Vectors::date('2100-01-04'));
        }));
        $this->assertTrue(BusinessCalendar::of(0)->isBusinessDay(Vectors::date('2100-01-04')));
        $this->assertSame('RANGE', $this->kind(function () use ($std) {
            $std->addBusinessDays(Vectors::date('2099-12-30'), 5);
        }));
        $this->assertSame('INVALID', $this->kind(function () {
            Adjust::ofCode(9);
        }));
        $this->assertSame('INVALID', $this->kind(function () use ($std) {
            $std->paymentDate(Vectors::date('2026-01-01'), -1, 1, 0, Adjust::NONE);
        }));
        // 毎日休み → 無限ループせず INVALID
        $all = [];
        $d = Vectors::date('2026-01-01');
        while ($d->format('Y') === '2026') {
            $all[] = $d;
            $d = $d->modify('+1 day');
        }
        $all[] = Vectors::date('2027-01-01');
        $this->assertSame('INVALID', $this->kind(function () use ($all) {
            BusinessCalendar::of(0)->withClosedDays($all)->addBusinessDays(Vectors::date('2025-12-31'), 1);
        }));
    }

    public function test時刻つきの日付と定義済みカレンダー(): void
    {
        $tz = new DateTimeZone('Asia/Tokyo');
        $std = BusinessCalendar::standard();
        $this->assertFalse($std->isBusinessDay(new DateTimeImmutable('2026-12-12 23:59:59', $tz)));
        $got = $std->addBusinessDays(new DateTimeImmutable('2026-12-25 18:30:00', $tz), 3);
        $this->assertSame('2026-12-30', $got->format('Y-m-d'));
        $this->assertFalse(BusinessCalendar::government()->isBusinessDay(Vectors::date('2026-12-29')));
        $this->assertTrue(BusinessCalendar::bank()->isBusinessDay(Vectors::date('2026-12-30')));
        $this->assertSame(BusinessCalendar::OFF_SAT | BusinessCalendar::OFF_SUN | BusinessCalendar::OFF_HOLIDAY, $std->flags());
        // withClosedDays は元のカレンダーを変えない
        $c = $std->withClosedDays([new DateTimeImmutable('2026-08-13 10:00:00')]);
        $this->assertFalse($c->isBusinessDay(Vectors::date('2026-08-13')));
        $this->assertTrue($std->isBusinessDay(Vectors::date('2026-08-13')));
        // 支払日の例（説明書_日付モジュール.md）
        $d = Vectors::date('2026-12-21');
        $this->assertSame('2027-02-10', $std->paymentDate($d, 20, 1, 10, Adjust::FOLLOWING)->format('Y-m-d'));
        $this->assertSame('2027-01-29', $std->paymentDate($d, 0, 1, 0, Adjust::PRECEDING)->format('Y-m-d'));
        $this->assertSame('2027-02-26', $std->paymentDate($d, 0, 2, 0, Adjust::PRECEDING)->format('Y-m-d'));
    }
}
