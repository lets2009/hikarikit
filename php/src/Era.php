<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeImmutable;
use MileageTechno\HikariKit\ComErrorCodes;

/** 元号。インスタンスは 5 つだけ（=== で比べられる） */
final class Era
{
    /** @var Era[]|null */
    private static $all = null;

    /** @var string */
    private $kanji;
    /** @var string */
    private $letter;
    /** @var int[] 始まりの日 [年, 月, 日] */
    private $start;
    /** @var int */
    private $code;

    private function __construct(int $code, string $kanji, string $letter, array $start)
    {
        $this->code = $code;
        $this->kanji = $kanji;
        $this->letter = $letter;
        $this->start = $start;
    }

    /** 明治・大正・昭和・平成・令和の順（C 版の元号番号 1〜5 に対応） */
    public static function values(): array
    {
        if (self::$all === null) {
            self::$all = [
                new Era(1, '明治', 'M', [1868, 1, 25]),
                new Era(2, '大正', 'T', [1912, 7, 30]),
                new Era(3, '昭和', 'S', [1926, 12, 25]),
                new Era(4, '平成', 'H', [1989, 1, 8]),
                new Era(5, '令和', 'R', [2019, 5, 1]),
            ];
        }
        return self::$all;
    }

    /** 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う） */
    public static function meiji(): Era
    {
        return self::values()[0];
    }

    public static function taisho(): Era
    {
        return self::values()[1];
    }

    public static function showa(): Era
    {
        return self::values()[2];
    }

    public static function heisei(): Era
    {
        return self::values()[3];
    }

    public static function reiwa(): Era
    {
        return self::values()[4];
    }

    /** C 版の元号番号（1〜5）から。範囲外は INVALID */
    public static function ofCode(int $code): Era
    {
        if ($code < 1 || $code > 5) {
            throw new HikariKitDateException(HikariKitDateException::INVALID, '元号の番号が不正です: ' . $code, ComErrorCodes::BAD_ENUM);
        }
        return self::values()[$code - 1];
    }

    /** "令和" */
    public function kanji(): string
    {
        return $this->kanji;
    }

    /** "R" */
    public function letter(): string
    {
        return $this->letter;
    }

    /** 元号の始まりの日 */
    public function start(): DateTimeImmutable
    {
        return DateUtil::make($this->start[0], $this->start[1], $this->start[2]);
    }

    /** 元号の始まりの年（西暦） */
    public function startYear(): int
    {
        return $this->start[0];
    }

    /** 元号の始まりの通し番号（内部用） */
    public function startSerial(): int
    {
        return DateUtil::serial($this->start[0], $this->start[1], $this->start[2]);
    }

    /** C 版の元号番号（明治=1 … 令和=5） */
    public function code(): int
    {
        return $this->code;
    }
}
