<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Time;

use MileageTechno\HikariKit\Bizcore\Table;
use MileageTechno\HikariKit\Bizcore\Str;

/**
 * 読み取りの関数が使う小さな部品（内部用）。
 *
 * @internal
 */
final class Util
{
    private function __construct()
    {
    }

    /** 人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白（半角の空白・タブ・CR・LF）を取る（NFKC は使わない）。 */
    public static function readText(string $text): string
    {
        return trim(Table::fullwidthAsciiToHalf($text), " \t\r\n");
    }

    /** ASCII の 0〜9 だけか（空は偽） */
    public static function digits(string $s): bool
    {
        return $s !== '' && preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    public static function startsWith(string $s, string $p): bool
    {
        return strncmp($s, $p, strlen($p)) === 0;
    }

    public static function endsWith(string $s, string $p): bool
    {
        $n = strlen($p);
        return strlen($s) >= $n && Str::sub($s, -$n) === $p;
    }

    /**
     * 最初の区切り $sep で 3 つに分ける（Python の str.partition）→ [前, 区切り（無ければ ''）, 後]
     *
     * @return string[]
     */
    public static function partition(string $s, string $sep): array
    {
        $i = strpos($s, $sep);
        if ($i === false) {
            return [$s, '', ''];
        }
        return [Str::sub($s, 0, $i), $sep, Str::sub($s, $i + strlen($sep))];
    }
}
