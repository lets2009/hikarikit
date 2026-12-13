<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Hiercode\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Hiercode\Hiercode;
use PHPUnit\Framework\TestCase;

final class HiercodeTest extends TestCase
{
    const SPEC = 'widths=2,2,3;sep=-';

    public function testHiercodeFullVectors(): void
    {
        $fns = Wire::functions('hiercode');
        $this->assertCount(11, $fns);
        $n = Wire::check($this, ['hiercode_basic.tsv', 'hiercode_convert.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testSplitAndJoin(): void
    {
        $this->assertSame(['01', '02', '003'], Hiercode::segments('01-02-003', self::SPEC));
        $this->assertSame('01-02-003', Hiercode::join(['01', '02', '003'], self::SPEC));
        $this->assertSame('01-02', Hiercode::parent('01-02-003', self::SPEC));
        $this->assertNull(Hiercode::parent('01', self::SPEC));
    }

    public function testNextSibling(): void
    {
        $this->assertSame('01-03', Hiercode::nextSibling(['01', '01-01', '01-02'], '01', self::SPEC, 0));
        $this->assertSame('01-02', Hiercode::nextSibling(['01', '01-01', '01-03'], '01', self::SPEC, 1));
    }

    public function testSpecErrorHasWhere(): void
    {
        try {
            Hiercode::level('01', 'widths=2,2;pad=2');
            $this->fail('!INVALID@pad が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@pad', $e->code());
        }
    }

    public function testValidateIsFalseForBadCode(): void
    {
        $this->assertTrue(Hiercode::validate('01-02', self::SPEC));
        $this->assertFalse(Hiercode::validate('01-00', self::SPEC));
        $this->assertFalse(Hiercode::validate('', self::SPEC));
        $this->assertFalse(Hiercode::validate('1-02', self::SPEC));
    }

    /** 段の中身が整数の形（"01"・"1E3"）でも、文字列の比べで扱う */
    public function testAncestorsAndSortAreStringBased(): void
    {
        $spec = 'widths=2,2;chars=alnum;sep=.';
        $this->assertFalse(Hiercode::isAncestor('1E.01', '1E.01', $spec));
        $this->assertTrue(Hiercode::isAncestor('1E', '1E.01', $spec));
        $this->assertFalse(Hiercode::isAncestor('10', '1E.01', $spec));
        $this->assertSame(['10', '1E', '1E.01'], Hiercode::sort(['1E.01', '1E', '10'], $spec));
        $this->assertSame(['1E'], Hiercode::ancestors('1E.01', $spec));
    }

    public function testSortIsStable(): void
    {
        $this->assertSame(['01', '01-01', '01-01', '02'], Hiercode::sort(['02', '01-01', '01', '01-01'], 'widths=2,2;sep=-'));
    }

    public function testToTableAndFromTable(): void
    {
        $spec = 'widths=2,2,3;sep=-';
        $this->assertSame([['01', ''], ['01-01', '01']], Hiercode::toTable(['01', '01-01'], $spec));
        $t = [['1', ''], ['2', '1'], ['3', '1'], ['4', '']];
        $this->assertSame([['1', '01'], ['2', '01-01'], ['3', '01-02'], ['4', '02']], Hiercode::fromTable($t, $spec));
        try {
            Hiercode::fromTable([['a', ''], ['b', 'a'], ['c', 'b'], ['d', 'c']], $spec);
            $this->fail('!RANGE が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!RANGE', $e->code());
        }
    }

    public function testPadAndNoSeparator(): void
    {
        $spec = 'widths=2,2;pad=1';
        $this->assertSame(['01', '02'], Hiercode::segments('0102', $spec));
        $this->assertSame(['01'], Hiercode::segments('0100', $spec));
        $this->assertSame('0100', Hiercode::join(['01'], $spec));
        $this->assertSame('0100', Hiercode::nextSibling(['0200'], '', $spec, 1));
    }
}
