<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Validate\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Validate\RuleCheck;
use MileageTechno\HikariKit\Validate\TableCheck;
use MileageTechno\HikariKit\Validate\ValueCheck;
use PHPUnit\Framework\TestCase;

/** validate のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class ValidateTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('validate');
        $this->assertCount(19, $fns);
        $this->assertGreaterThan(2000, Wire::check($this, ['validate_value.tsv', 'validate_rule.tsv', 'validate_table.tsv'], $fns));
    }

    // ---- API のテスト

    public function testValue(): void
    {
        $this->assertTrue(ValueCheck::isInteger('-12'));
        $this->assertFalse(ValueCheck::isInteger('１２'));
        $this->assertTrue(ValueCheck::isDate('2026/12/11', 1));
        $this->assertFalse(ValueCheck::isDate('2026-02-29', 0));
        $this->assertTrue(ValueCheck::matchesMask('123-4567', '999-9999'));
    }

    public function testRule(): void
    {
        $this->assertSame(0, RuleCheck::checkValue('2026-02-28', 'date', ['0']));
        $this->assertSame(113, RuleCheck::checkValue('2026-02-30', 'date', ['0']));
        $this->assertSame(101, RuleCheck::checkValue(' ', 'required', []));
        $this->assertSame(0, RuleCheck::checkValue('', 'int', []));
    }

    public function testTable(): void
    {
        $got = TableCheck::check([['1', 'abc'], ['', '2']], [['1', 'required'], ['2', 'int']], '');
        $this->assertSame([['1', '2', '111', '整数ではありません', 'abc'], ['2', '1', '101', '必須項目が空です', '']], $got);
        $this->assertSame([['101', '必須項目が空です', '1'], ['111', '整数ではありません', '1']], TableCheck::summary($got));
    }

    public function testSumBeyond64Bit(): void
    {
        $rr = [['sumeq', '1', '2', '3']];
        $this->assertSame([], TableCheck::checkRows([['1', '9223372036854775808', '-9223372036854775807']], $rr, ''));
        $this->assertSame('187', TableCheck::checkRows([['1', '10000000000000000000', '10000000000000000000']], [['prodeq', '1', '2', '3']], '')[0][2]);
    }
}
