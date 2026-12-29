<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number\Tests;

use MileageTechno\HikariKit\Number\CheckDigits;
use MileageTechno\HikariKit\Number\PhoneNumbers;
use MileageTechno\HikariKit\Number\HikariKitNumberException;
use PHPUnit\Framework\TestCase;

/** 全言語共通の正解表（tests/vectors/number_*.tsv）で照合する */
class NumberVectorsTest extends TestCase
{
    private static function valid(string $kind, string $s): bool
    {
        switch ($kind) {
            case 'mynumber':
                return CheckDigits::isValidMyNumber($s);
            case 'corporate':
                return CheckDigits::isValidCorporateNumber($s);
            case 'invoice':
                return CheckDigits::isValidInvoiceNumber($s);
            case 'gtin':
                return CheckDigits::isValidGtin($s);
            case 'luhn':
                return CheckDigits::isValidLuhn($s);
        }
        throw new \InvalidArgumentException($kind);
    }

    private static function check(string $kind, string $body): string
    {
        try {
            switch ($kind) {
                case 'mynumber':
                    return (string) CheckDigits::myNumberCheckDigit($body);
                case 'corporate':
                    return (string) CheckDigits::corporateNumberCheckDigit($body);
                case 'gtin':
                    return (string) CheckDigits::gtinCheckDigit($body);
                case 'luhn':
                    return (string) CheckDigits::luhnCheckDigit($body);
            }
        } catch (HikariKitNumberException $e) {
            return '!INVALID';
        }
        throw new \InvalidArgumentException($kind);
    }

    private static function fmt(callable $f): string
    {
        try {
            return $f();
        } catch (HikariKitNumberException $e) {
            return '!INVALID';
        }
    }

    /** @param string[] $ng */
    private function assertNone(array $ng, int $rows, int $min = 1): void
    {
        $this->assertGreaterThanOrEqual($min, $rows, '正解表の行が少なすぎます');
        $this->assertSame([], $ng, implode("\n", $ng));
    }

    public function test番号の検査(): void
    {
        $ng = [];
        $rows = NumberVectors::read('number_valid.tsv');
        foreach ($rows as $r) {
            $got = self::valid($r[0], $r[1]) ? '1' : '0';
            if ($got !== $r[2]) {
                $ng[] = "{$r[0]} [{$r[1]}] 期待={$r[2]} 結果={$got}";
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function test検査用数字の計算(): void
    {
        $ng = [];
        $rows = NumberVectors::read('number_check.tsv');
        foreach ($rows as $r) {
            $got = self::check($r[0], $r[1]);
            if ($got !== $r[2]) {
                $ng[] = "{$r[0]} [{$r[1]}] 期待={$r[2]} 結果={$got}";
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function test正規化(): void
    {
        $ng = [];
        $rows = NumberVectors::read('number_normalize.tsv');
        foreach ($rows as $r) {
            $got = CheckDigits::normalize($r[0]);
            if ($got !== $r[1]) {
                $ng[] = "[{$r[0]}] 期待={$r[1]} 結果={$got}";
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function test電話番号(): void
    {
        $ng = [];
        $rows = NumberVectors::read('number_phone.tsv');
        foreach ($rows as $r) {
            $got = self::fmt(function () use ($r) {
                return PhoneNumbers::formatPhone($r[0]);
            });
            if ($got !== $r[1]) {
                $ng[] = "[{$r[0]}] 期待={$r[1]} 結果={$got}";
            }
            if (PhoneNumbers::isValidPhone($r[0]) === (strpos($r[1], '!') === 0)) {
                $ng[] = "isValidPhone [{$r[0]}]";
            }
        }
        $this->assertNone($ng, count($rows), 401);
    }

    public function test郵便番号(): void
    {
        $ng = [];
        $rows = NumberVectors::read('number_postal.tsv');
        foreach ($rows as $r) {
            $got = self::fmt(function () use ($r) {
                return PhoneNumbers::formatPostalCode($r[0]);
            });
            if ($got !== $r[1]) {
                $ng[] = "[{$r[0]}] 期待={$r[1]} 結果={$got}";
            }
        }
        $this->assertNone($ng, count($rows));
    }

    public function testNullは偽(): void
    {
        $this->assertFalse(CheckDigits::isValidMyNumber(null));
        $this->assertFalse(CheckDigits::isValidCorporateNumber(null));
        $this->assertFalse(CheckDigits::isValidInvoiceNumber(null));
        $this->assertFalse(CheckDigits::isValidGtin(null));
        $this->assertFalse(CheckDigits::isValidLuhn(null));
        $this->assertNull(CheckDigits::normalize(null));
        $this->assertFalse(PhoneNumbers::isValidPhone(null));
        $this->assertTrue(CheckDigits::isValidInvoiceNumber(CheckDigits::normalize('Ｔ７０００－０１２０－５０００２')));
    }

    public function testNullは例外(): void
    {
        foreach ([
            function () { return CheckDigits::luhnCheckDigit(null); },
            function () { return CheckDigits::myNumberCheckDigit(null); },
            function () { return PhoneNumbers::formatPhone(null); },
            function () { return PhoneNumbers::formatPostalCode(null); },
        ] as $f) {
            try {
                $f();
                $this->fail('例外になるはずです');
            } catch (HikariKitNumberException $e) {
                $this->assertStringContainsString('値なし', $e->getMessage());   // null は文の本体ではなく「（引数 body: 値なし）」で伝える
            }
        }
    }

    public function test不正なUTF8(): void
    {
        $bad = "\xE3\x81"; // 途中で切れた UTF-8
        $this->assertFalse(CheckDigits::isValidLuhn("42\xFF"));
        $this->assertFalse(CheckDigits::isValidGtin($bad));
        $this->assertFalse(PhoneNumbers::isValidPhone("03-1234-567\xFF"));
        foreach ([
            function () use ($bad) { return CheckDigits::normalize($bad); },
            function () use ($bad) { return PhoneNumbers::formatPhone("03-1234-5678" . $bad); },
            function () use ($bad) { return PhoneNumbers::formatPostalCode("100-0001" . $bad); },
            function () use ($bad) { return CheckDigits::gtinCheckDigit("4901234" . $bad); },
        ] as $f) {
            try {
                $f();
                $this->fail('例外になるはずです');
            } catch (HikariKitNumberException $e) {
                $this->assertInstanceOf(\InvalidArgumentException::class, $e);
            }
        }
    }

    public function test末尾の改行は数字ではない(): void
    {
        $this->assertFalse(CheckDigits::isValidLuhn("79927398713\n"));
        $this->assertTrue(CheckDigits::isValidLuhn('79927398713'));
    }
}
