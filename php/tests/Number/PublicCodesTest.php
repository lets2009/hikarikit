<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number\Tests;

use MileageTechno\HikariKit\Number\PublicCodes;
use MileageTechno\HikariKit\Number\HikariKitNumberException;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/code_*.tsv）で照合する */
class PublicCodesTest extends TestCase
{
    private static function calc(callable $f): string
    {
        try {
            return (string) $f();
        } catch (HikariKitNumberException $e) {
            return '!INVALID';
        }
    }

    private static function b(bool $v): string
    {
        return $v ? '1' : '0';
    }

    /** @param string[] $ng */
    private static function check(array &$ng, string $expect, string $got, string $label): void
    {
        if ($expect !== $got) {
            $ng[] = "{$label} 期待={$expect} 結果={$got}";
        }
    }

    public function test地方公共団体コード(): void
    {
        $ng = [];
        $rows = NumberVectors::read('code_lg.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[1], self::b(PublicCodes::isValidLocalGovernmentCode($r[0])), "lg [{$r[0]}]");
        }
        foreach (NumberVectors::read('code_lg_check.tsv') as $r) {
            self::check($ng, $r[1], self::calc(function () use ($r) {
                return PublicCodes::localGovernmentCodeCheckDigit($r[0]);
            }), "lg cd [{$r[0]}]");
        }
        $this->assertGreaterThan(1900, count($rows));
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function test学校コード(): void
    {
        $ng = [];
        $rows = NumberVectors::read('code_school.tsv');
        foreach ($rows as $r) {
            self::check($ng, $r[1], self::b(PublicCodes::isValidSchoolCode($r[0])), "school strict [{$r[0]}]");
            self::check($ng, $r[2], self::b(PublicCodes::isValidSchoolCode($r[0], true)), "school lenient [{$r[0]}]");
        }
        foreach (NumberVectors::read('code_school_check.tsv') as $r) {
            self::check($ng, $r[1], self::calc(function () use ($r) {
                return PublicCodes::schoolCodeCheckDigit($r[0]);
            }), "school cd [{$r[0]}]");
        }
        $this->assertGreaterThan(0, count($rows));
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function test保険者番号と都道府県(): void
    {
        $ng = [];
        foreach (NumberVectors::read('code_insurer.tsv') as $r) {
            self::check($ng, $r[1], self::b(PublicCodes::isValidInsurerNumber($r[0])), "insurer [{$r[0]}]");
        }
        foreach (NumberVectors::read('code_prefecture.tsv') as $r) {
            self::check($ng, $r[1], PublicCodes::prefectureName($r[0]) ?? '!INVALID', "pref [{$r[0]}]");
        }
        self::check($ng, '!INVALID', self::calc(function () {
            return PublicCodes::insurerNumberCheckDigit('011300');
        }), 'insurer cd 6');
        self::check($ng, '2', self::calc(function () {
            return PublicCodes::insurerNumberCheckDigit('0113001');
        }), 'insurer cd');
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function testNullは偽または例外(): void
    {
        $this->assertNull(PublicCodes::prefectureName(null));
        $this->assertFalse(PublicCodes::isValidLocalGovernmentCode(null));
        $this->assertFalse(PublicCodes::isValidSchoolCode(null, true));
        $this->assertFalse(PublicCodes::isValidInsurerNumber(null));
        foreach ([
            function () {
                PublicCodes::localGovernmentCodeCheckDigit(null);
            },
            function () {
                PublicCodes::schoolCodeCheckDigit(null);
            },
            function () {
                PublicCodes::insurerNumberCheckDigit(null);
            },
        ] as $f) {
            try {
                $f();
                $this->fail('例外になるはず');
            } catch (HikariKitNumberException $e) {
                $this->addToAssertionCount(1);
            }
        }
        // 検査数字の計算は形だけを見る（都道府県番号 48 の資料の例も計算できる）
        $this->assertGreaterThanOrEqual(0, PublicCodes::schoolCodeCheckDigit('B14821234567'));
    }
}
