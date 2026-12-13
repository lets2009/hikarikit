<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money\Tests;

use MileageTechno\HikariKit\Money\InvoiceLine;
use MileageTechno\HikariKit\Money\KanjiNumbers;
use MileageTechno\HikariKit\Money\Rounding;
use MileageTechno\HikariKit\Money\Tax;
use MileageTechno\HikariKit\Money\HikariKitMoneyException;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/money_*.tsv）で照合する */
class MoneyVectorsTest extends TestCase
{
    private static function attempt(callable $f): string
    {
        try {
            return (string) $f();
        } catch (HikariKitMoneyException $e) {
            return '!INVALID';
        }
    }

    /** @param string[] $ng */
    private static function check(array &$ng, string $expect, string $got, string $label): void
    {
        if ($expect !== $got) {
            $ng[] = "{$label} 期待={$expect} 結果={$got}";
        }
    }

    /** @param string[] $ng */
    private function assertNone(array $ng, int $rows): void
    {
        $this->assertGreaterThanOrEqual(10, $rows, '正解表の行が少なすぎます');
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function test端数処理(): void
    {
        $ng = [];
        $rows = MoneyVectors::read('money_round.tsv');
        foreach ($rows as $r) {
            for ($m = 0; $m < 4; $m++) {
                self::check($ng, $r[2 + $m], self::attempt(function () use ($r, $m) {
                    return Tax::round((int) $r[0], (int) $r[1], Rounding::ofCode($m));
                }), "round {$r[0]}/{$r[1]} mode={$m}");
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function test外税(): void
    {
        $ng = [];
        $rows = MoneyVectors::read('money_tax.tsv');
        foreach ($rows as $r) {
            $net = (int) $r[0];
            $rate = (int) $r[1];
            for ($m = 0; $m < 4; $m++) {
                self::check($ng, $r[2 + $m], self::attempt(function () use ($net, $rate, $m) {
                    return Tax::taxOfNet($net, $rate, $m);
                }), "tax {$net} {$rate}% mode={$m}");
                if ($r[2 + $m][0] !== '!') {
                    self::check($ng, (string) ($net + (int) $r[2 + $m]), self::attempt(function () use ($net, $rate, $m) {
                        return Tax::grossOfNet($net, $rate, $m);
                    }), "gross {$net} mode={$m}");
                }
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function test内税(): void
    {
        $ng = [];
        $rows = MoneyVectors::read('money_tax_included.tsv');
        foreach ($rows as $r) {
            $gross = (int) $r[0];
            $rate = (int) $r[1];
            for ($m = 0; $m < 4; $m++) {
                self::check($ng, $r[2 + $m], self::attempt(function () use ($gross, $rate, $m) {
                    return Tax::taxInGross($gross, $rate, $m);
                }), "taxIn {$gross} {$rate}% mode={$m}");
                if ($r[2 + $m][0] !== '!') {
                    self::check($ng, (string) ($gross - (int) $r[2 + $m]), self::attempt(function () use ($gross, $rate, $m) {
                        return Tax::netOfGross($gross, $rate, $m);
                    }), "net {$gross} mode={$m}");
                }
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function testインボイス(): void
    {
        $ng = [];
        $rows = MoneyVectors::read('money_invoice.tsv');
        foreach ($rows as $r) {
            $lines = [];
            foreach (explode(';', $r[0]) as $p) {
                if ($p !== '') {
                    $x = explode(':', $p);
                    $lines[] = new InvoiceLine((int) $x[0], (int) $x[1]);
                }
            }
            $inclusive = $r[1] === '1';
            $mode = (int) $r[2];
            self::check($ng, $r[3], self::attempt(function () use ($lines, $inclusive, $mode) {
                $parts = [];
                foreach (Tax::invoice($lines, $inclusive, Rounding::ofCode($mode)) as $t) {
                    $parts[] = $t->rate() . ':' . $t->net() . ':' . $t->tax() . ':' . $t->gross();
                }
                return implode(';', $parts);
            }), "invoice [{$r[0]}] inclusive={$r[1]} mode={$r[2]}");
        }
        $this->assertNone($ng, count($rows));
    }

    public function test漢数字と大字(): void
    {
        $ng = [];
        $rows = MoneyVectors::read('money_kanji.tsv');
        foreach ($rows as $r) {
            $n = (int) $r[0];
            self::check($ng, $r[1], self::attempt(function () use ($n) {
                return KanjiNumbers::toKanji($n);
            }), "kanji {$n}");
            self::check($ng, $r[2], self::attempt(function () use ($n) {
                return KanjiNumbers::toDaiji($n);
            }), "daiji {$n}");
            self::check($ng, $r[3], self::attempt(function () use ($n) {
                return KanjiNumbers::receiptAmount($n);
            }), "receipt {$n}");
        }
        $commas = MoneyVectors::read('money_commas.tsv');
        foreach ($commas as $r) {
            self::check($ng, $r[1], self::attempt(function () use ($r) {
                return KanjiNumbers::withCommas((int) $r[0]);
            }), "commas {$r[0]}");
        }
        $this->assertNone($ng, count($rows) + count($commas));
    }

    public function testその他(): void
    {
        $this->assertSame(3, Rounding::ofCode(3));
        $this->assertSame(8, PHP_INT_SIZE);
        $this->assertSame(-2, Tax::round(-3, 2, Rounding::HALF_UP));
        // 端数処理の境目: 大きな数でも桁あふれしない（float にならない）
        $v = Tax::round(PHP_INT_MAX, 2, Rounding::HALF_UP);
        $this->assertSame(intdiv(PHP_INT_MAX, 2) + 1, $v);
        $this->assertSame(intdiv(PHP_INT_MAX, 2), Tax::round(PHP_INT_MAX, 2, Rounding::DOWN));
        $this->assertSame(intdiv(PHP_INT_MAX, 2) + 1, Tax::round(PHP_INT_MAX, 2, Rounding::UP));
        // 4611686018427387903 は奇数 → 偶数の 4611686018427387904 へ
        $this->assertSame(4611686018427387904, Tax::round(PHP_INT_MAX, 2, Rounding::HALF_EVEN));
        $this->assertSame(-(intdiv(PHP_INT_MAX, 2) + 1), Tax::round(-PHP_INT_MAX, 2, Rounding::HALF_UP));
        $this->assertSame(PHP_INT_MAX, Tax::round(PHP_INT_MAX, 1, Rounding::HALF_EVEN));
        // 境目の金額（10^15 未満の最大）
        $this->assertSame(1000000000000000 - 1 + 99999999999999, Tax::grossOfNet(999999999999999, 10, Rounding::DOWN));
        $this->assertSame(999999999999999, Tax::netOfGross(999999999999999, 0, Rounding::UP));
    }

    public function test例外(): void
    {
        $bad = [
            function () { Rounding::ofCode(4); },
            function () { Rounding::ofCode(-1); },
            function () { Tax::round(1, 0, Rounding::DOWN); },
            function () { Tax::round(1, -5, Rounding::DOWN); },
            function () { Tax::round(1, 2, 9); },
            function () { Tax::round(PHP_INT_MIN, 2, Rounding::DOWN); },
            function () { Tax::taxOfNet(1000000000000000, 10, Rounding::DOWN); },
            function () { Tax::taxOfNet(-1000000000000000, 10, Rounding::DOWN); },
            function () { Tax::taxOfNet(100, 101, Rounding::DOWN); },
            function () { Tax::taxInGross(100, -1, Rounding::DOWN); },
            function () { Tax::invoice([new InvoiceLine(10, 1000000000000000)], false, Rounding::DOWN); },
            function () { KanjiNumbers::toKanji(-1); },
            function () { KanjiNumbers::toDaiji(10000000000000000); },
            function () { KanjiNumbers::receiptAmount(0); },
            function () { KanjiNumbers::withCommas(PHP_INT_MIN); },
        ];
        foreach ($bad as $i => $f) {
            try {
                $f();
                $this->fail("例外にならなかった: #{$i}");
            } catch (HikariKitMoneyException $e) {
                $this->assertNotSame('', $e->getMessage());
            }
        }
        $this->assertSame('', implode(',', Tax::invoice([], false, Rounding::DOWN)));
    }
}
