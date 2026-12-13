<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Csv\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** csv のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class CsvTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('csv');
        $this->assertCount(16, $fns);
        $this->assertGreaterThan(500, Wire::check($this, ['csv_line.tsv', 'csv_sheet.tsv', 'csv_cell.tsv'], $fns));
    }

}
