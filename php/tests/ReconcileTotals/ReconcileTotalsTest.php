<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\ReconcileTotals\Tests;

use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\ReconcileTotals\Totals;
use PHPUnit\Framework\TestCase;

/** reconcile_totals のテスト（全言語共通の正解表を、実行役の表の全関数・全件で照合する） */
final class ReconcileTotalsTest extends TestCase
{
    public function testAllFunctionsAgainstVectors(): void
    {
        $fns = Wire::functions('reconcile_totals');
        $this->assertCount(12, $fns);
        $this->assertGreaterThan(400, Wire::check($this, ['reconcile_totals_hash.tsv', 'reconcile_totals_totals.tsv'], $fns));
    }

    // ---- API のテスト

    public function testHashAndSum(): void
    {
        $this->assertSame('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', Totals::sha256Hex('abc'));
        $this->assertSame('1400.50', Totals::columnSum([['1,000'], ['500.50'], ['△100']], 1, ''));
        $this->assertSame(Totals::columnHash([['a'], ['b']], 1, ''), Totals::columnHash([['b'], ['a']], 1, ''));
        $this->assertNotSame(Totals::columnHashOrdered([['a'], ['b']], 1, ''), Totals::columnHashOrdered([['b'], ['a']], 1, ''));
    }

    public function testSumBeyond64BitMidwayIsFine(): void
    {
        $this->assertSame('1', Totals::columnSum([['9223372036854775808'], ['-9223372036854775807']], 1, ''));
        try {
            Totals::columnSum([['9223372036854775807'], ['1']], 1, '');
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame(HikariKitError::RANGE, $e->getKind());
        }
    }

    public function testShape(): void
    {
        try {
            Totals::compareTotals([['1', 'sum']], []);
            $this->fail();
        } catch (HikariKitError $e) {
            $this->assertSame(HikariKitError::PROTOCOL, $e->getKind());
        }
    }
}
