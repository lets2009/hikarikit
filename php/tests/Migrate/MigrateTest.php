<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Migrate\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Migrate\Convert;
use MileageTechno\HikariKit\Migrate\Value;
use PHPUnit\Framework\TestCase;

/** migrate のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class MigrateTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('migrate');
        $this->assertCount(18, $fns);
        $this->assertGreaterThan(2000, Wire::check($this, ['migrate_blank_bool.tsv', 'migrate_number.tsv', 'migrate_text.tsv', 'migrate_convert_value.tsv', 'migrate_convert_table.tsv'], $fns));
    }

    // ---- API
    public function testValueConversion(): void
    {
        $this->assertTrue(Value::isBlank("\tNULL\n"));
        $this->assertNull(Value::parseBool('n/a'));
        $this->assertTrue(Value::parseBool(' 有 '));
        $this->assertSame('-1234.50', Value::parseNumber('△1,234.50円', 0));
        $this->assertSame('1.24', Value::setScale('1.235', 2, 1));
        $this->assertSame('abc', Value::fitText('abcdef', 3, 0, 0));
        $this->assertSame('B', Value::splitPart('A,B,C', ',', 2));
        $this->assertSame('18446744073709551615', Value::fitInt('18446744073709551615', 64, false));
    }

    public function testTableConversion(): void
    {
        $defs = [['ID', '1', 'pad', '5', '0'], ['日付', '2', 'wareki']];
        $got = Convert::apply([['1', '令和8年1月5日'], ['22', 'R7.12.31']], $defs, '');
        $this->assertSame([['00001', '2026-01-05'], ['00022', '2025-12-31']], $got);
        $this->assertSame(2, Convert::checkDefs($defs, 2));
    }

    public function testErrorKindAndWhere(): void
    {
        try {
            Value::parseNumber('abc', 0);
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame(HikariKitError::PARSE, $e->getKind());
        }
        try {
            Convert::apply([['x']], [['A', '1', 'number']], '');
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@1:1', $e->code());
        }
        try {
            Convert::apply([['x']], [['A', '1', 'copy']], 'foo=1');
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@foo', $e->code());
        }
    }

}
