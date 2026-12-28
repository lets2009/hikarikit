<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

use MileageTechno\HikariKit\ComErrorCodes;

/**
 * UTF-8 とコードポイント配列の変換（mbstring に頼らない）。
 * 厳密な UTF-8（RFC 3629）だけを受け付ける。過長表現・サロゲート（U+D800〜DFFF）・U+10FFFF 超は不正。
 *
 * @internal
 */
final class Utf8
{
    private function __construct()
    {
    }

    /**
     * UTF-8 の文字列をコードポイントの配列にする。
     *
     * @return int[]
     * @throws HikariKitTextException 不正な UTF-8 のとき。getIndex() は不正な箇所までに読めたコードポイント数
     */
    public static function decode(string $s): array
    {
        $out = [];
        $n = strlen($s);
        for ($i = 0; $i < $n;) {
            $b = ord($s[$i]);
            if ($b < 0x80) {
                $out[] = $b;
                $i++;
                continue;
            }
            if ($b >= 0xC2 && $b <= 0xDF) {
                $len = 2;
                $c = $b & 0x1F;
                $lo = 0x80;
                $hi = 0xBF;
            } elseif ($b >= 0xE0 && $b <= 0xEF) {
                $len = 3;
                $c = $b & 0x0F;
                $lo = $b === 0xE0 ? 0xA0 : 0x80;
                $hi = $b === 0xED ? 0x9F : 0xBF;
            } elseif ($b >= 0xF0 && $b <= 0xF4) {
                $len = 4;
                $c = $b & 0x07;
                $lo = $b === 0xF0 ? 0x90 : 0x80;
                $hi = $b === 0xF4 ? 0x8F : 0xBF;
            } else {
                throw self::bad(count($out), ComErrorCodes::INVALID_UTF8);
            }
            if ($i + $len > $n) {
                throw self::bad(count($out), ComErrorCodes::INVALID_UTF8);
            }
            for ($k = 1; $k < $len; $k++) {
                $x = ord($s[$i + $k]);
                // 2 バイト目だけ範囲が狭い（過長・サロゲート・範囲外の排除）
                $min = $k === 1 ? $lo : 0x80;
                $max = $k === 1 ? $hi : 0xBF;
                if ($x < $min || $x > $max) {
                    throw self::bad(count($out), ComErrorCodes::INVALID_UTF8);
                }
                $c = ($c << 6) | ($x & 0x3F);
            }
            $out[] = $c;
            $i += $len;
        }
        return $out;
    }

    /** コードポイント 1 つを UTF-8 にする */
    public static function encode(int $c): string
    {
        if ($c < 0x80) {
            return chr($c);
        }
        if ($c < 0x800) {
            return chr(0xC0 | ($c >> 6)) . chr(0x80 | ($c & 0x3F));
        }
        if ($c < 0x10000) {
            return chr(0xE0 | ($c >> 12)) . chr(0x80 | (($c >> 6) & 0x3F)) . chr(0x80 | ($c & 0x3F));
        }
        return chr(0xF0 | ($c >> 18)) . chr(0x80 | (($c >> 12) & 0x3F))
            . chr(0x80 | (($c >> 6) & 0x3F)) . chr(0x80 | ($c & 0x3F));
    }

    /**
     * コードポイントの配列を UTF-8 にする
     *
     * @param int[] $cps
     */
    public static function encodeAll(array $cps): string
    {
        $parts = [];
        foreach ($cps as $c) {
            $parts[] = self::encode($c);
        }
        return implode('', $parts);
    }

    private static function bad(int $index, string $errorCode): HikariKitTextException
    {
        return new HikariKitTextException($index, '不正な UTF-8 です: 位置 ' . $index, $errorCode);
    }
}
