<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesText\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\DatesCalc\HikariKitCalcException;
use MileageTechno\HikariKit\DatesCalc\Tests\DatesExtVectors;
use MileageTechno\HikariKit\DatesText\DateText as T;
use PHPUnit\Framework\TestCase;

/** 日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を全件照合） */
class DatesTextTest extends TestCase
{
    private static function d(string $s): DateTimeImmutable
    {
        return new DateTimeImmutable($s . ' 00:00:00', new DateTimeZone('UTC'));
    }

    public function testAllFunctionsAgainstVectors(): void
    {
        $D = [DatesExtVectors::class, 'dateArg'];
        $fns = [
            'dates.text.parse_date' => function ($a) { return T::parseDate($a); },
            'dates.text.format_date' => function ($a, $b) use ($D) { return T::formatDate($D($a), $b); },
            'dates.text.format_range' => function ($a, $b, $c) use ($D) { return T::formatRange($D($a), $D($b), (int) $c); },
            'dates.text.parse_year_month' => function ($a) { return T::parseYearMonth($a); },
            'dates.text.format_year_month' => function ($a, $b) { return T::formatYearMonth($a, (int) $b); },
        ];
        $this->assertCount(5, $fns);
        $n = DatesExtVectors::check($this, ['dates_ext_text_parse.tsv', 'dates_ext_text_format.tsv'], $fns);
        $this->assertGreaterThan(800, $n);
    }

    public function testParseReturnsDateObject(): void
    {
        $this->assertSame('2026-01-05', T::parseDate('令和8年1月5日（月）')->format('Y-m-d'));
        $this->assertSame('2019-05-01', T::parseDate('令和元年5月1日')->format('Y-m-d'));
    }

    public function testErrorKinds(): void
    {
        $cases = [['1/5', 'PARSE'], ['2026/2/30', 'INVALID'], ['2026年1月5日(火)', 'INVALID'], ['平成32年1月1日', 'INVALID']];
        foreach ($cases as $c) {
            try {
                T::parseDate($c[0]);
                $this->fail($c[0] . ' は誤りになるはず');
            } catch (HikariKitCalcException $e) {
                $this->assertSame($c[1], $e->getKind(), $c[0]);
            }
        }
    }

    public function testFormat(): void
    {
        $this->assertSame('令和8年12月10日(木)', T::formatDate(self::d('2026-12-10'), 'ggge年m月d日(aaa)'));
        $this->assertSame('2026年4月1日〜30日', T::formatRange(self::d('2026-04-01'), self::d('2026-04-30'), T::RANGE_SEIREKI_SHORT));
    }
}
