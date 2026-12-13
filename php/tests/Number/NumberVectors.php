<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number\Tests;

/** 全言語共通の正解表（tests/vectors の TSV）を読む */
final class NumberVectors
{
    public static function dir(): string
    {
        $env = getenv('HIKARIKIT_VECTORS');
        return ($env !== false && $env !== '') ? $env : __DIR__ . '/../../../tests/vectors';
    }

    /**
     * 見出しとコメント（# で始まる行）を除いた行。各行は列の配列（空の列も残す）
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
}
