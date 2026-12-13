<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed;

use MileageTechno\HikariKit\Bizcore\Utf8 as U8;

/** 文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。 */
final class Width
{
    private function __construct()
    {
    }

    /** CP932 に直したときのバイト数。 */
    public static function byteLength(string $s, int $other): int
    {
        Util::otherOk($other);
        return Util::byteLength(U8::cps($s), $other);
    }

    /** width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。 */
    public static function fits(string $s, int $width, int $other): bool
    {
        Util::otherOk($other);
        Util::widthArg($width);
        return Util::byteLength(U8::cps($s), $other) <= $width;
    }

    /** width バイトに収まる先頭の部分（全角を半分に切らない）。 */
    public static function truncate(string $s, int $width, int $other): string
    {
        Util::otherOk($other);
        Util::widthArg($width);
        return U8::fromCps(Util::truncate(U8::cps($s), $width, $other));
    }
}
