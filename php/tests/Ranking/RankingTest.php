<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ranking\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Ranking\Abc;
use MileageTechno\HikariKit\Ranking\Rank;
use PHPUnit\Framework\TestCase;

final class RankingTest extends TestCase
{
    public function testRankingFullVectors(): void
    {
        $fns = Wire::functions('ranking');
        $this->assertCount(8, $fns);
        $n = Wire::check($this, ['ranking_abc.tsv', 'ranking_rank.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testRank(): void
    {
        $this->assertSame(['1', '2', '2', '4'], Rank::rank(['5', '20', '20', '50'], 1, 0));
        $this->assertSame(['1.0', '2.5', '2.5', '4.0'], Rank::rank(['50', '20', '20', '5'], 0, 2));
    }

    public function testAbc(): void
    {
        $r = Abc::classify([['a', '500'], ['b', '300'], ['c', '100'], ['d', '60'], ['e', '40']], 'a=70;b=90');
        $this->assertSame(['A', 'B', 'B', 'C', 'C'], array_map(function ($x) {
            return $x[5];
        }, $r));
        try {
            Abc::classify([['a', '1']], 'a=70');
            $this->fail('!INVALID@b が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID@b', $e->code());
        }
    }
}
