<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Allocate\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** allocate のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class AllocateTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('allocate');
        $this->assertCount(13, $fns);
        $this->assertGreaterThan(1000, Wire::check($this, ['allocate_split.tsv', 'allocate_price.tsv', 'allocate_average.tsv'], $fns));
    }

}
