<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Doitsu\Tests;

use MileageTechno\HikariKit\Doitsu\Cluster;
use MileageTechno\HikariKit\Doitsu\Score;
use MileageTechno\HikariKit\Doitsu\HikariKitDoitsuException;
use MileageTechno\HikariKit\Text\Tests\TextVectors;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する */
class DoitsuVectorsTest extends TestCase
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
            if ($line !== '' && $line[0] === '#') {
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

    /** 実行役の list（| 区切り。\| \\ を戻す） */
    private static function lst(string $s): array
    {
        $out = [];
        $cur = '';
        $n = strlen($s);
        for ($i = 0; $i < $n; $i++) {
            $c = $s[$i];
            if ($c === '\\' && $i + 1 < $n) {
                $cur .= $s[++$i];
            } elseif ($c === '|') {
                $out[] = $cur;
                $cur = '';
            } else {
                $cur .= $c;
            }
        }
        $out[] = $cur;
        return $out;
    }

    private static function outcome(callable $f): string
    {
        try {
            return $f();
        } catch (HikariKitDoitsuException $e) {
            return '!INVALID';
        }
    }

    /** @param \MileageTechno\HikariKit\Doitsu\GroupRow[]|\MileageTechno\HikariKit\Doitsu\PairRow[] $rows */
    private static function format(array $rows): string
    {
        $out = [];
        foreach ($rows as $r) {
            $out[] = implode('|', $r->toList());
        }
        return implode(';', $out);
    }

    /** @param string[] $ng */
    private function done(array $ng, int $rows): void
    {
        $this->assertGreaterThan(0, $rows, '正解表の行がありません');
        $this->assertSame([], array_slice($ng, 0, 20), count($ng) . ' 件の不一致');
    }

    public function testScorePair(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('doitsu_score_pair.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                return (string) Score::pair(self::lst($r[0]), self::lst($r[1]), $r[2]);
            });
            if ($got !== $r[3]) {
                $ng[] = 'pair 行 ' . $n . ' spec=' . $r[2] . "\n  期待=[" . $r[3] . "]\n  結果=[" . $got . ']';
            }
        }
        $this->done($ng, $n);
    }

    public function testClusterGroup(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('doitsu_cluster_group.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                return self::format(Cluster::group(self::table($r[0]), $r[1]));
            });
            if ($got !== $r[2]) {
                $ng[] = 'group 行 ' . $n . ' spec=' . $r[1] . "\n  期待=[" . $r[2] . "]\n  結果=[" . $got . ']';
            }
        }
        $this->done($ng, $n);
    }

    public function testClusterPairs(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('doitsu_cluster_pairs.tsv') as $r) {
            $n++;
            $got = self::outcome(function () use ($r) {
                return self::format(Cluster::pairs(self::table($r[0]), $r[1]));
            });
            if ($got !== $r[2]) {
                $ng[] = 'pairs 行 ' . $n . ' spec=' . $r[1] . "\n  期待=[" . $r[2] . "]\n  結果=[" . $got . ']';
            }
        }
        $this->done($ng, $n);
    }

    public function testUsageExample(): void
    {
        $master = [
            ['C0001', 'サンプル商事株式会社', 'サンプルショウジ', '03-0000-1234', '000-0001', '架空市中央区1丁目2番3号'],
            ['C0002', '株式会社サンプル商事', 'さんぷるしょうじ', '0300001234', '0000001', '架空市中央区1-2-3サンプルビル'],
            ['C0003', 'サンプル商会', 'サンプルショウカイ', '03-0000-1299', '000-0001', '架空市中央区1-2-9'],
        ];
        $f = 'fields=2:company:50,3:kana:20,4:phone:20,6:address:10';
        $this->assertSame('95|2:100,3:100,4:100,6:50', (string) Score::pair($master[0], $master[1], $f));
        $g = Cluster::group($master, $f . ';threshold=80;block=2:company:2,4:phone:4');
        $this->assertSame(1, $g[0]->getCluster());
        $this->assertSame(1, $g[1]->getCluster());
        $this->assertSame(3, $g[2]->getCluster());
    }

    public function testInvalidSpec(): void
    {
        $this->expectException(HikariKitDoitsuException::class);
        Score::pair(['a'], ['a'], 'threshold=80');
    }
}
