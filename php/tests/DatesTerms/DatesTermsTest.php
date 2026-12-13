<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesTerms\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use PHPUnit\Framework\TestCase;

/** dates_terms のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class DatesTermsTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('dates_terms');
        $this->assertCount(18, $fns);
        $this->assertGreaterThan(3000, Wire::check($this, ['dates_terms_terms.tsv', 'dates_terms_closing.tsv', 'dates_terms_payment.tsv', 'dates_terms_contract.tsv', 'dates_terms_prorate.tsv', 'dates_terms_recur.tsv'], $fns));
    }

}
