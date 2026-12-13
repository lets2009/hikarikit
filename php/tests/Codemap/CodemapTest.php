<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Codemap\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Codemap\CodeMap;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** codemap のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class CodemapTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('codemap');
        $this->assertCount(12, $fns);
        $this->assertGreaterThan(700, Wire::check($this, ['codemap_apply.tsv', 'codemap_check.tsv'], $fns));
    }

    // ---- API
    public function testApply(): void
    {
        $mp = [['A01', 'N01'], ['A02', 'N02']];
        $this->assertSame('N01', CodeMap::apply('A01', $mp, ''));
        $this->assertSame('Z', CodeMap::apply('Z', $mp, 'missing=1'));
        $this->assertSame(['N01', 'N02'], CodeMap::applyAll(['A01', 'A02'], $mp, ''));
        try {
            CodeMap::apply('Q', $mp, '');
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame(HikariKitError::INVALID, $e->getKind());
        }
    }

    public function testCheck(): void
    {
        $got = CodeMap::check([['a', 'b'], ['b', 'a']], '');
        $this->assertSame(['6', '6'], array_map(function ($r) {
            return $r[3];
        }, $got));
        $this->assertSame([['1', 'a'], ['1', 'b']], CodeMap::findCycles([['a', 'b'], ['b', 'a']], ''));
    }

    public function testNumericLookingKeys(): void
    {
        // 整数に見える文字列のキーも文字列のまま扱う（"1" と "01" は別のコード）
        $this->assertSame('X', CodeMap::apply('1', [['1', 'X'], ['01', 'Y']], ''));
        $this->assertSame(['1', '01'], CodeMap::unused([], [['1', 'X'], ['01', 'Y']], ''));
    }

}
