<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

use MileageTechno\HikariKit\Bizcore\Str;

/** バイト列の先頭の BOM。 */
final class Bom
{
    private function __construct()
    {
    }

    /** @return array{0: string, 1: int} */
    private static function kind(string $d): array
    {
        if (Str::sub($d, 0, 3) === "\xef\xbb\xbf") {
            return ['utf8', 3];
        }
        if (Str::sub($d, 0, 4) === "\xff\xfe\x00\x00") {
            return ['utf32le', 4];
        }
        if (Str::sub($d, 0, 4) === "\x00\x00\xfe\xff") {
            return ['utf32be', 4];
        }
        if (Str::sub($d, 0, 2) === "\xff\xfe") {
            return ['utf16le', 2];
        }
        if (Str::sub($d, 0, 2) === "\xfe\xff") {
            return ['utf16be', 2];
        }
        return ['none', 0];
    }

    /** BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none。 */
    public static function detect(string $data): string
    {
        return self::kind($data)[0];
    }

    /** 先頭の BOM を取り除く（無ければそのまま）。 */
    public static function strip(string $data): string
    {
        return Str::sub($data, self::kind($data)[1]);
    }
}
