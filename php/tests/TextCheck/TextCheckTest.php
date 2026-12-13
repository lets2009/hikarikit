<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\TextCheck\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** text_check のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class TextCheckTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('text_check');
        $this->assertCount(22, $fns);
        $this->assertGreaterThan(500, Wire::check($this, ['text_check_kind.tsv', 'text_check_clean.tsv'], $fns));
    }

}
