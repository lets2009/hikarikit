<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DecimalFormat\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** decimal_format のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class DecimalFormatTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('decimal_format');
        $this->assertCount(9, $fns);
        $this->assertGreaterThan(2000, Wire::check($this, ['decimal_format_packed.tsv', 'decimal_format_zoned.tsv', 'decimal_format_binary.tsv'], $fns));
    }

}
