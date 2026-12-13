<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates\Tests;

use DateTimeImmutable;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\BusinessCalendar;

/** 全言語共通の正解表（tests/vectors の CSV）を読む */
final class Vectors
{
    public static function dir(): string
    {
        $env = getenv('HIKARIKIT_VECTORS');
        return ($env !== false && $env !== '') ? $env : __DIR__ . '/../../tests/vectors';
    }

    /**
     * 見出しとコメントを除いた行。各行は列の配列（末尾の空の列も残す）
     *
     * @return string[][]
     */
    public static function read(string $name): array
    {
        $lines = file(self::dir() . '/' . $name, FILE_IGNORE_NEW_LINES);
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
            $rows[] = explode(',', $line);
        }
        return $rows;
    }

    public static function date(string $s): DateTimeImmutable
    {
        return new DateTimeImmutable($s, new DateTimeZone('UTC'));
    }

    /** @return DateTimeImmutable[] */
    public static function extra(string $s): array
    {
        $r = [];
        if ($s !== '') {
            foreach (explode(';', $s) as $t) {
                $r[] = self::date($t);
            }
        }
        return $r;
    }

    public static function calendar(string $flags, string $extra): BusinessCalendar
    {
        return BusinessCalendar::of((int) $flags)->withClosedDays(self::extra($extra));
    }
}
