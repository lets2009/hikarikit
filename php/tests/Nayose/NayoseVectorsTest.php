<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Nayose\Tests;

use MileageTechno\HikariKit\Nayose\CompanyParts;
use MileageTechno\HikariKit\Nayose\Nayose;
use MileageTechno\HikariKit\Nayose\HikariKitNayoseException;
use MileageTechno\HikariKit\Text\Tests\TextVectors;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する */
class NayoseVectorsTest extends TestCase
{
    /**
     * 見出しとコメントを除いた行（空の行も飛ばす。空の列は残す）
     *
     * @return string[][]
     */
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

    /** 成功なら結果、HikariKitNayoseException なら "!INVALID" */
    private static function outcome(callable $f): string
    {
        try {
            return $f();
        } catch (HikariKitNayoseException $e) {
            return '!INVALID';
        }
    }

    /** @param string[] $ng */
    private static function check(array &$ng, string $expect, string $got, string $label): void
    {
        if ($expect !== $got) {
            $ng[] = $label . "\n  期待=[" . $expect . "]\n  結果=[" . $got . ']';
        }
    }

    /** @param string[] $ng */
    private function done(array $ng, int $rows): void
    {
        $this->assertGreaterThan(0, $rows, '正解表の行がありません');
        $this->assertSame([], array_slice($ng, 0, 20), count($ng) . ' 件の不一致');
    }

    public function testConstants(): void
    {
        $this->assertSame(63, Nayose::STANDARD);
        $this->assertSame(255, Nayose::LOOSE);
        $this->assertSame(
            Nayose::WIDTH | Nayose::COMPAT | Nayose::KANJI | Nayose::SPACE | Nayose::CASE | Nayose::HYPHEN,
            Nayose::STANDARD
        );
        $this->assertSame(Nayose::STANDARD | Nayose::SYMBOL | Nayose::KANA_LOOSE, Nayose::LOOSE);
    }

    public function testText(): void
    {
        $ng = [];
        $n = 0;
        foreach (['nayose_text.tsv', 'nayose_text_table.tsv'] as $file) {
            foreach (self::read($file) as $r) {
                $n++;
                self::check($ng, $r[2], self::outcome(function () use ($r) {
                    return Nayose::normalizeText($r[0], (int) $r[1]);
                }), $file . ' [' . $r[0] . '] flags=' . $r[1]);
            }
        }
        fwrite(STDERR, '  nayose text ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testStandardKanji(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_kanji.tsv') as $r) {
            $n++;
            self::check($ng, $r[1], Nayose::standardKanji($r[0]), 'kanji [' . $r[0] . ']');
        }
        fwrite(STDERR, '  nayose kanji ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testCompany(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_company.tsv') as $r) {
            $n++;
            self::check($ng, $r[3], self::outcome(function () use ($r) {
                return Nayose::normalizeCompany($r[0], (int) $r[1], (int) $r[2]);
            }), 'company [' . $r[0] . '] flags=' . $r[1] . ' mode=' . $r[2]);
        }
        fwrite(STDERR, '  nayose company ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testCompanyParts(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_company_parts.tsv') as $r) {
            $n++;
            $p = Nayose::companyParts($r[0]);
            self::check(
                $ng,
                $r[1] . "\t" . $r[2] . "\t" . $r[3],
                $p->getType() . "\t" . $p->getPosition() . "\t" . $p->getBody(),
                'parts [' . $r[0] . ']'
            );
        }
        fwrite(STDERR, '  nayose parts ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testPerson(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_person.tsv') as $r) {
            $n++;
            self::check($ng, $r[2], self::outcome(function () use ($r) {
                return Nayose::normalizePerson($r[0], (int) $r[1]);
            }), 'person [' . $r[0] . '] flags=' . $r[1]);
        }
        fwrite(STDERR, '  nayose person ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testKana(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_kana.tsv') as $r) {
            $n++;
            self::check($ng, $r[2], self::outcome(function () use ($r) {
                return Nayose::normalizeKana($r[0], (int) $r[1]);
            }), 'kana [' . $r[0] . '] flags=' . $r[1]);
        }
        fwrite(STDERR, '  nayose kana ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testAddress(): void
    {
        $ng = [];
        $n = 0;
        foreach (self::read('nayose_address.tsv') as $r) {
            $n++;
            self::check($ng, $r[2], self::outcome(function () use ($r) {
                return Nayose::normalizeAddress($r[0], (int) $r[1]);
            }), 'address [' . $r[0] . '] flags=' . $r[1]);
        }
        fwrite(STDERR, '  nayose address ' . $n . " 件\n");
        $this->done($ng, $n);
    }

    public function testOutOfRange(): void
    {
        foreach ([-1, 256] as $f) {
            try {
                Nayose::normalizeText('a', $f);
                $this->fail('flags ' . $f);
            } catch (HikariKitNayoseException $e) {
                $this->assertTrue(true);
            }
        }
        foreach ([3, -1] as $m) {
            try {
                Nayose::normalizeCompany('a', 0, $m);
                $this->fail('corp_mode ' . $m);
            } catch (HikariKitNayoseException $e) {
                $this->assertTrue(true);
            }
        }
        $this->assertSame('', Nayose::normalizeText('', 255));
    }

    public function testInvalidUtf8(): void
    {
        $this->expectException(HikariKitNayoseException::class);
        Nayose::normalizeText("\xFF", 0);
    }

    public function testTabAndNewlineAreSpaces(): void
    {
        $this->assertSame('山田太郎花子', Nayose::normalizeText("山田\t太郎\n花子", Nayose::SPACE));
        $this->assertSame('山田 太郎', Nayose::normalizePerson("\t山田 太郎\r\n", 0));
    }

    public function testNonBmp(): void
    {
        $this->assertSame('吉', Nayose::standardKanji('𠮷'));
        $this->assertSame('𠮷田', Nayose::normalizeText('𠮷田', 0));
        $this->assertInstanceOf(CompanyParts::class, Nayose::companyParts('𠮷田株式会社'));
    }
}
