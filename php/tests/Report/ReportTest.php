<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Report\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Report\Format;
use MileageTechno\HikariKit\Report\LineBreak;
use MileageTechno\HikariKit\Report\Page;
use PHPUnit\Framework\TestCase;

final class ReportTest extends TestCase
{
    public function testReportFullVectors(): void
    {
        $fns = Wire::functions('report');
        $this->assertCount(10, $fns);
        $n = Wire::check($this, ['report_break.tsv', 'report_format.tsv', 'report_page.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testSubtotalsAndGrandTotal(): void
    {
        $rows = [['甲', '1'], ['甲', '2'], ['乙', '3']];
        $r = LineBreak::insertTotals($rows, 'keys=1;sum=2');
        $this->assertSame(['D', 'D', 'S1', 'D', 'S1', 'G'], array_column($r, 0));
        $this->assertSame('6', $r[count($r) - 1][2]);
    }

    public function testAccumulationOver64BitsIsFineWhenOutputFits(): void
    {
        $m = '999999999999999';
        $rows = array_merge(array_fill(0, 9300, ['a', $m]), array_fill(0, 9300, ['a', '-' . $m]));
        $r = LineBreak::insertTotals($rows, 'sum=2;detail=0');
        $this->assertSame([['G', '', '0']], $r);
        try {
            LineBreak::insertTotals(array_fill(0, 9300, ['a', $m]), 'sum=2;detail=0');
            $this->fail('!RANGE が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!RANGE', $e->code());
        }
    }

    public function testDisplay(): void
    {
        $this->assertSame(8, Format::displayWidth('ｱ日本ABC'));
        $this->assertSame('   -1,234', Format::amount('-1234', 9, 0, true, false));
    }

    public function testBreakLevelsAndRunningTotal(): void
    {
        $rows = [['a', '1'], ['a', '2'], ['b', '3']];
        $this->assertSame([0, 0, 1], LineBreak::breakLevels($rows, '1'));
        $this->assertSame(['1', '3', '3'], LineBreak::runningTotal($rows, 'keys=1;sum=2'));
    }

    public function testPagesAndCarry(): void
    {
        $this->assertSame([1, 3], Page::breaks(['D', 'D', 'D', 'D'], 2, ''));
        $this->assertSame([1, 1, 2, 2], Page::numbers(['D', 'D', 'D', 'D'], 2, ''));
        $this->assertSame([['1', '0', '3', '3'], ['2', '3', '4', '7']], Page::carry(['1', '2', '3', '1'], [1, 1, 2, 2]));
    }

    public function testFitAndAmountStyles(): void
    {
        $this->assertSame('日本  ', Format::fit('日本', 6, 0, 0));
        $this->assertSame('  日本', Format::fit('日本', 6, 1, 0));
        $this->assertSame('日本ａ', Format::fit('日本ａｂ', 6, 0, 1));
        $this->assertSame('▲1,234', Format::amount('-1234', 0, 1, true, false));
        $this->assertSame('（１，２３４）', Format::amount('-1234', 0, 3, true, true));
        try {
            Format::fit('日本', 3, 0, 0);
            $this->fail('!RANGE が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!RANGE', $e->code());
        }
        try {
            Format::displayWidth("a\tb");
            $this->fail('!INVALID が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID', $e->code());
        }
    }

    public function testBlankRepeats(): void
    {
        $rows = [['a', 'x'], ['a', 'y'], ['b', 'y']];
        $this->assertSame([['a', 'x'], ['', 'y'], ['b', 'y']], Format::blankRepeats($rows, 'cols=1'));
    }
}
