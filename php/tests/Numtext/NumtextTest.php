<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** numtext のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class NumtextTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('numtext');
        $this->assertCount(10, $fns);
        $this->assertGreaterThan(2000, Wire::check($this, ['numtext_parse.tsv', 'numtext_kanji.tsv', 'numtext_format.tsv'], $fns));
    }

}
