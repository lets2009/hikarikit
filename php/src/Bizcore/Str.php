<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

/**
 * 文字列（バイト列）の小さな部品。PHP 7.4 の substr は、開始がちょうど文字列の長さのとき false を返す（PHP 8 は空文字）。
 * 7.4 でも 8 以降でも同じに動くように、常に string を返す。
 */
final class Str
{
    private function __construct()
    {
    }

    /** substr（常に string。開始が長さ以上なら空文字） */
    public static function sub(string $s, int $start, ?int $length = null): string
    {
        $n = strlen($s);
        if ($start >= $n) {
            return '';
        }
        $r = $length === null ? substr($s, $start) : substr($s, $start, $length);
        return $r === false ? '' : $r;
    }

    /**
     * 文字数（コードポイント）を、バイト数に揃える: ASCII でない 1 文字を 1 バイト（DEL）にする。
     * 長さ・位置の検査を、手本（Python 版）の文字数のとおりに行うための部品（元の文字は数字でも区切りでもないので、検査の結果は変わらない）。
     */
    public static function cpFold(string $s): string
    {
        $r = preg_replace('/[^\x00-\x7F]/u', "\x7F", $s);
        return $r === null ? $s : $r;
    }

    public static function startsWith(string $s, string $p, int $offset = 0): bool
    {
        return self::sub($s, $offset, strlen($p)) === $p;
    }

    public static function endsWith(string $s, string $p): bool
    {
        $n = strlen($p);
        return $n === 0 || (strlen($s) >= $n && substr($s, -$n) === $p);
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
        return [substr($s, 0, $i), $sep, self::sub($s, $i + strlen($sep))];
    }
}
