<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\Era;
use MileageTechno\HikariKit\Dates\HikariKitDateException;
use MileageTechno\HikariKit\Dates\Wareki;
use PHPUnit\Framework\TestCase;

class WarekiTest extends TestCase
{
    public function test書式(): void
    {
        $ng = [];
        $n = 0;
        foreach (Vectors::read('wareki.csv') as $r) {
            $d = Vectors::date($r[0]);
            foreach ([Wareki::KANJI, Wareki::KANJI_NUM, Wareki::ALPHA, Wareki::ALPHA_PAD] as $st) {
                $expect = $r[1 + $st];
                try {
                    $got = Wareki::format($d, $st);
                } catch (HikariKitDateException $e) {
                    $got = $e->getKind();
                }
                if ($expect !== $got) {
                    $ng[] = "{$r[0]} style=$st 期待=$expect 結果=$got";
                }
                $n++;
            }
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertGreaterThan(0, $n);
    }

    public function test読み取り(): void
    {
        $ng = [];
        $n = 0;
        foreach (Vectors::read('wareki_parse.csv') as $r) {
            try {
                $got = Wareki::parse($r[0])->format('Y-m-d');
            } catch (HikariKitDateException $e) {
                $got = $e->getKind();
            }
            if ($r[1] !== $got) {
                $ng[] = "[{$r[0]}] 期待={$r[1]} 結果=$got";
            }
            $n++;
        }
        $this->assertSame([], $ng, implode("\n", $ng));
        $this->assertGreaterThan(0, $n);
    }

    public function test元号と年(): void
    {
        $this->assertSame(Era::reiwa(), Wareki::eraOf(Vectors::date('2019-05-01')));
        $this->assertSame(1, Wareki::eraYear(Vectors::date('2019-05-01')));
        $this->assertSame('1989-01-07', Wareki::toDate(Era::showa(), 64, 1, 7)->format('Y-m-d'));
        $this->assertSame('令和8年12月8日', Wareki::format(Vectors::date('2026-12-08')));
        $this->assertSame(5, Era::reiwa()->code());
        $this->assertSame('令和', Era::ofCode(5)->kanji());
        $this->assertSame('R', Era::reiwa()->letter());
        $this->assertSame('2019-05-01', Era::reiwa()->start()->format('Y-m-d'));
    }

    public function testエラー種別(): void
    {
        $kind = function (callable $f): string {
            try {
                $f();
            } catch (HikariKitDateException $e) {
                return $e->getKind();
            }
            return 'なし';
        };
        $this->assertSame('INVALID', $kind(function () {
            Wareki::toDate(Era::showa(), 64, 1, 8);
        }));
        $this->assertSame('PARSE', $kind(function () {
            Wareki::parse(null);
        }));
        $this->assertSame('PARSE', $kind(function () {
            Wareki::parse("\xff\xfe");
        }));
        $this->assertSame('RANGE', $kind(function () {
            Wareki::format(Vectors::date('1872-12-31'));
        }));
        $this->assertSame('INVALID', $kind(function () {
            Wareki::parse('平成31年5月1日');
        }));
        $this->assertNull(Wareki::tryParse('でたらめ'));
        $this->assertSame('2019-05-01', Wareki::tryParse('Ｒ１．５．１')->format('Y-m-d'));
    }

    public function test例外はInvalidArgumentException(): void
    {
        $this->expectException(\InvalidArgumentException::class);
        Wareki::parse('でたらめ');
    }

    public function test時刻つきの日付とタイムゾーン(): void
    {
        $a = new DateTimeImmutable('2019-05-01 23:59:59', new DateTimeZone('Asia/Tokyo'));
        $b = new DateTimeImmutable('2019-04-30 23:59:59', new DateTimeZone('America/Los_Angeles'));
        $c = new \DateTime('2019-05-01 00:00:00', new DateTimeZone('Pacific/Kiritimati'));
        $this->assertSame('令和元年5月1日', Wareki::format($a));
        $this->assertSame('平成31年4月30日', Wareki::format($b));
        $this->assertSame('R01.05.01', Wareki::format($c, Wareki::ALPHA_PAD));
        $this->assertSame(Era::reiwa(), Wareki::eraOf($a));
    }
}
