<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tree\Tests;

use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Dates\Tests\Wire;
use MileageTechno\HikariKit\Tree\Tree;
use PHPUnit\Framework\TestCase;

final class TreeTest extends TestCase
{
    /** @var array<int, array<int, string>> */
    private $t = [['a', ''], ['b', 'a'], ['c', 'a'], ['d', 'b']];

    public function testTreeFullVectors(): void
    {
        $fns = Wire::functions('tree');
        $this->assertCount(18, $fns);
        $n = Wire::check($this, ['tree_diag.tsv', 'tree_order.tsv', 'tree_query.tsv'], $fns);
        $this->assertGreaterThan(100, $n);
    }

    public function testDescendantsAndDepth(): void
    {
        $this->assertSame(['b', 'd', 'c'], Tree::descendants($this->t, 'a', false));
        $this->assertSame(3, Tree::depth($this->t, 'd', 1));
        $this->assertSame('a', Tree::lowestCommonAncestor($this->t, 'd', 'c'));
    }

    public function testCycleAndDiagnosis(): void
    {
        $this->assertTrue(Tree::hasCycle([['a', 'b'], ['b', 'a']]));
        $this->assertSame([['ORPHAN', 'c', 'zzz']], Tree::check([['a', ''], ['c', 'zzz']]));
        try {
            Tree::roots([['a', 'b'], ['b', 'a']]);
            $this->fail('!INVALID が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!INVALID', $e->code());
        }
    }

    /** 整数の形の id（"1"・"007"）が配列のキーで int になっても、id の文字列がそのまま返る */
    public function testIntegerLikeIds(): void
    {
        $t = [['1', ''], ['007', '1'], ['2', '1'], ['-5', '2']];
        $this->assertSame(['1', '007', '2', '-5'], Tree::descendants($t, '1', true));
        $this->assertSame([['1', '1', '1'], ['1.1', '007', '2'], ['1.2', '2', '2'], ['1.2.1', '-5', '3']], Tree::dfsOrder($t, 0));
        $this->assertSame(['-5'], Tree::leaves([['1', ''], ['-5', '1']]));
        $this->assertSame(['1'], Tree::roots($t));
        $this->assertSame(['2', '1'], Tree::ancestors($t, '-5'));
    }

    public function testRollupSumsBeyond64Bits(): void
    {
        $m = '999999999999999';
        $rows = [['r', '', '0']];
        for ($i = 0; $i < 9300; $i++) {
            $rows[] = ['x' . $i, 'r', $m];
        }
        try {
            Tree::rollup($rows, 0);
            $this->fail('!RANGE が出るはず');
        } catch (HikariKitError $e) {
            $this->assertSame('!RANGE', $e->code());
        }
        $this->assertSame('9301', Tree::rollup($rows, 1)[0][2]);
    }

    public function testDeepChainDoesNotRecurse(): void
    {
        $rows = [['n0', '']];
        for ($i = 1; $i < 20000; $i++) {
            $rows[] = ['n' . $i, 'n' . ($i - 1)];
        }
        $this->assertSame(19999, Tree::depth($rows, 'n19999', 0));
        $this->assertSame(['n19999'], Tree::leaves($rows));
    }

    public function testSortedOrderIsByteOrder(): void
    {
        $t = [['r', ''], ['b', 'r'], ['a', 'r'], ['B', 'r']];
        $o = Tree::dfsOrder($t, 1);
        $this->assertSame(['r', 'B', 'a', 'b'], array_column($o, 1));
    }
}
