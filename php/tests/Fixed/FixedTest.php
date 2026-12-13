<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** fixed のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class FixedTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('fixed');
        $this->assertCount(11, $fns);
        $this->assertGreaterThan(500, Wire::check($this, ['fixed_width.tsv', 'fixed_pad.tsv', 'fixed_record.tsv'], $fns));
    }

}
