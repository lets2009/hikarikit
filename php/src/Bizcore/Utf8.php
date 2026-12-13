<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

/**
 * UTF-8 の文字列をコードポイント（Unicode の 1 文字）に分ける小さな部品（mbstring に頼らない）。
 * Python の str のように、文字の数え方はコードポイント。不正なバイトは 1 バイトを 1 文字（U+FFFD）として数える（落ちない）。
 */
final class Utf8
{
    private function __construct()
    {
    }

    /**
     * コードポイントの配列
     *
     * @return int[]
     */
    public static function cps(string $s): array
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
            $len = 0;
            $c = 0;
            if ($b >= 0xC2 && $b <= 0xDF) {
                $len = 2;
                $c = $b & 0x1F;
            } elseif ($b >= 0xE0 && $b <= 0xEF) {
                $len = 3;
                $c = $b & 0x0F;
            } elseif ($b >= 0xF0 && $b <= 0xF4) {
                $len = 4;
                $c = $b & 0x07;
            }
            $ok = $len > 0 && $i + $len <= $n;
            if ($ok) {
                for ($k = 1; $k < $len; $k++) {
                    $x = ord($s[$i + $k]);
                    if (($x & 0xC0) !== 0x80) {
                        $ok = false;
                        break;
                    }
                    $c = ($c << 6) | ($x & 0x3F);
                }
            }
            if (!$ok) {
                $out[] = 0xFFFD;
                $i++;
                continue;
            }
            $out[] = $c;
            $i += $len;
        }
        return $out;
    }

    /** コードポイントの数 */
    public static function length(string $s): int
    {
        return count(self::cps($s));
    }

    /**
     * 1 文字ずつの文字列の配列
     *
     * @return string[]
     */
    public static function chars(string $s): array
    {
        $out = [];
        foreach (self::cps($s) as $c) {
            $out[] = self::encode($c);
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
        return chr(0xF0 | ($c >> 18)) . chr(0x80 | (($c >> 12) & 0x3F)) . chr(0x80 | (($c >> 6) & 0x3F)) . chr(0x80 | ($c & 0x3F));
    }

    /**
     * コードポイントの配列を UTF-8 にする
     *
     * @param int[] $cps
     */
    public static function fromCps(array $cps): string
    {
        $s = '';
        foreach ($cps as $c) {
            $s .= self::encode($c);
        }
        return $s;
    }
}
