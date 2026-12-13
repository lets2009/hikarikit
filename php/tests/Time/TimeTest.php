<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Time\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** time のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class TimeTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('time');
        $this->assertCount(16, $fns);
        $this->assertGreaterThan(500, Wire::check($this, ['time_clock.tsv', 'time_duration.tsv', 'time_datetime.tsv'], $fns));
    }

}
