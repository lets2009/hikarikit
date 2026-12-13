<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Delta\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Delta\Diff;
use PHPUnit\Framework\TestCase;

/** delta のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class DeltaTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('delta');
        $this->assertCount(7, $fns);
        $this->assertGreaterThan(300, Wire::check($this, ['delta_diff.tsv'], $fns));
    }

    // ---- API
    public function testDiff(): void
    {
        $before = [['1', 'a'], ['2', 'b'], ['3', 'c']];
        $after = [['1', 'a'], ['2', 'bb'], ['4', 'd']];
        $this->assertSame([['4', 'd']], Diff::added($before, $after, 'key=1'));
        $this->assertSame([['3', 'c']], Diff::deleted($before, $after, 'key=1'));
        $this->assertSame([1, 1, 1, 1], Diff::summary($before, $after, 'key=1'));
        $this->assertFalse(Diff::isSame($before, $after, 'key=1'));
        $this->assertTrue(Diff::isSame($before, $before, 'key=1'));
    }

    public function testSpec(): void
    {
        try {
            Diff::diff([], [], '');
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@key', $e->code());
        }
    }

}
