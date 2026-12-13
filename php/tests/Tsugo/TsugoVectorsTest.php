<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tsugo\Tests;

use MileageTechno\HikariKit\Tsugo\Combination;
use MileageTechno\HikariKit\Tsugo\MatchRow;
use MileageTechno\HikariKit\Tsugo\Matcher;
use MileageTechno\HikariKit\Tsugo\HikariKitTsugoException;
use MileageTechno\HikariKit\Text\Tests\TextVectors;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する */
class TsugoVectorsTest extends TestCase
{
    /** @return string[][] */
    private static function read(string $name): array
    {
        $lines = file(TextVectors::dir() . '/' . $name, FILE_IGNORE_NEW_LINES);
        if ($lines === false) {
            throw new \RuntimeException('正解表が読めません: ' . $name);
        }
        $rows = [];
        $header = true;
        foreach ($lines as $line) {
            $line = rtrim($line, "\r");
            if ($line === '' || $line[0] === '#') {
                continue;
            }
            if ($header) {
                $header = false;
                continue;
            }
            $rows[] = explode("\t", $line);
        }
        return $rows;
    }

    /** 実行役の table（行 ; 列 |。セルの中は \; \| \\） */
    private static function table(string $s): array
    {
        if ($s === '') {
            return [];
        }
        $rows = [];
        $row = [];
        $cur = '';
        $n = strlen($s);
        for ($i = 0; $i < $n; $i++) {
            $c = $s[$i];
            if ($c === '\\' && $i + 1 < $n) {
                $cur .= $s[++$i];
            } elseif ($c === '|') {
                $row[] = $cur;
                $cur = '';
            } elseif ($c === ';') {
                $row[] = $cur;
                $rows[] = $row;
                $row = [];
                $cur = '';
            } else {
                $cur .= $c;
            }
        }
        $row[] = $cur;
        $rows[] = $row;
        return $rows;
    }

    /** @param MatchRow[] $rows */
    private static function format(array $rows): string
    {
        $out = [];
        foreach ($rows as $r) {
            $out[] = implode('|', $r->toList());
        }
        return implode(';', $out);
    }

    private static function outcome(callable $f): string
    {
        try {
            return $f();
        } catch (HikariKitTsugoException $e) {
            return '!INVALID';
        }
    }

    /** @param string[] $ng */
    private function done(array $ng, int $rows): void
    {
        $this->assertGreaterThan(0, $rows, '正解表の行がありません');
        $this->assertSame([], array_slice($ng, 0, 20), count($ng) . ' 件の不一致');
    }

    public function testReconcile(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('tsugo_reconcile.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                return self::format(Matcher::reconcile(self::table($r[0]), self::table($r[1]), $r[2]));
            });
            if ($got !== $r[3]) {
                $ng[] = 'reconcile 行 ' . $n . ' spec=' . $r[2] . "\n  期待=[" . $r[3] . "]\n  結果=[" . $got . ']';
            }
        }
        fwrite(STDERR, '  tsugo reconcile ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testSummary(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('tsugo_summary.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                $rows = [];
                foreach (self::table($r[0]) as $x) {
                    $rows[] = new MatchRow($x[0], 0, 0, '');
                }
                return Matcher::summary($rows);
            });
            if ($got !== $r[1]) {
                $ng[] = 'summary [' . $r[0] . "]\n  期待=[" . $r[1] . "]\n  結果=[" . $got . ']';
            }
        }
        fwrite(STDERR, '  tsugo summary ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testFind(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('tsugo_find.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                $amounts = $r[0] === '' ? [] : array_map('intval', explode('|', $r[0]));
                return implode('|', Combination::find($amounts, (int) $r[1], $r[2]));
            });
            if ($got !== $r[3]) {
                $ng[] = 'find [' . $r[0] . '] target=' . $r[1] . ' spec=' . $r[2] . "\n  期待=[" . $r[3] . "]\n  結果=[" . $got . ']';
            }
        }
        fwrite(STDERR, '  tsugo find ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testNormGroupsCompanyForms(): void
    {
        $rows = Matcher::reconcile([['㈱サンプル商事']], [['（株）サンプル商事']], 'key=1:1;norm=63');
        $this->assertSame('MATCH|1|1|', implode('|', $rows[0]->toList()));
        $rows = Matcher::reconcile([['㈱サンプル商事']], [['（株）サンプル商事']], 'key=1:1');
        $this->assertSame('LEFT', $rows[0]->getStatus());
    }

    public function testInvalidSpec(): void
    {
        $this->expectException(HikariKitTsugoException::class);
        Matcher::reconcile([['a']], [['a']], 'cmp=1:1:text:0');
    }

    public function testFindDefault(): void
    {
        $this->assertSame([1, 2, 3, 4], Combination::find([3000, 5000, 2000, 7000], 17000));
        $this->assertSame([], Combination::find([], 100));
    }
}
