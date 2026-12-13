<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** encoding のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class EncodingTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('encoding');
        $this->assertCount(18, $fns);
        $this->assertGreaterThan(500, Wire::check($this, ['encoding_utf.tsv', 'encoding_cp932.tsv', 'encoding_ebcdic.tsv', 'encoding_custom.tsv'], $fns));
    }

}
