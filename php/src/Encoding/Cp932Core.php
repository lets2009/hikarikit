<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Encoding;

/**
 * CP932（Windows の Shift_JIS）の表と 1 文字の変換。表は Cp932Data（tools/embed_encoding.py の生成物）から最初に使うときに読む。
 *
 * 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
 * 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
 * IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。
 *
 * @internal
 */
final class Cp932Core
{
    /** @var array<int, int>|null 2 バイトのコード → Unicode の 1 文字（BMP） */
    private static $dec = null;
    /** @var array<int, int>|null Unicode → 2 バイトのコード（同じ字は上の順で最初のもの） */
    private static $enc = null;

    private function __construct()
    {
    }

    private static function rank(int $code): int
    {
        $a = $code >> 8;
        if ($a === 0x87) {
            return 1;
        }
        if ($a >= 0xFA && $a <= 0xFC) {
            return 2;
        }
        if ($a === 0xED || $a === 0xEE) {
            return 3;
        }
        return 0;
    }

    private static function load(): void
    {
        if (self::$dec !== null) {
            return;
        }
        $dec = [];
        foreach (explode("\n", Cp932Data::text()) as $line) {
            if ($line === '' || $line[0] === '#') {
                continue;
            }
            $p = preg_split('/\s+/', trim($line));
            $code = hexdec($p[0]);
            $uni = hexdec($p[1]);
            $n = (int) $p[2];
            for ($k = 0; $k < $n; $k++) {
                $dec[$code + $k] = $uni + $k;
            }
        }
        // 順位の小さい・コードの小さいものを残す
        $enc = [];
        $best = [];
        foreach ($dec as $code => $uni) {
            $key = self::rank($code) * 65536 + $code;
            if (!isset($best[$uni]) || $key < $best[$uni]) {
                $best[$uni] = $key;
                $enc[$uni] = $code;
            }
        }
        self::$dec = $dec;
        self::$enc = $enc;
    }

    /** 1 文字（コードポイント）→ バイト列（表せなければ null） */
    public static function encodeChar(int $o): ?string
    {
        if ($o < 0x80) {
            return chr($o);
        }
        if ($o >= 0xFF61 && $o <= 0xFF9F) {
            return chr($o - 0xFF61 + 0xA1);
        }
        self::load();
        if (!isset(self::$enc[$o])) {
            return null;
        }
        $code = self::$enc[$o];
        return chr($code >> 8) . chr($code & 0xFF);
    }

    /** CP932 のバイト数（1 か 2）。表せない文字は null。 */
    public static function width(int $o): ?int
    {
        if ($o < 0x80 || ($o >= 0xFF61 && $o <= 0xFF9F)) {
            return 1;
        }
        self::load();
        return isset(self::$enc[$o]) ? 2 : null;
    }

    public static function isLead(int $b): bool
    {
        return ($b >= 0x81 && $b <= 0x9F) || ($b >= 0xE0 && $b <= 0xFC);
    }

    public static function isTrail(int $b): bool
    {
        return ($b >= 0x40 && $b <= 0x7E) || ($b >= 0x80 && $b <= 0xFC);
    }

    /**
     * data の i の先頭の 1 文字を読む。戻りは [文字（コードポイント）か null, 使うバイト数]。null は読めない（使うバイト数は読み飛ばす長さ）。
     *
     * @return array{0: ?int, 1: int}
     */
    public static function decodeAt(string $data, int $i): array
    {
        $b = ord($data[$i]);
        if ($b < 0x80) {
            return [$b, 1];
        }
        if ($b >= 0xA1 && $b <= 0xDF) {
            return [$b - 0xA1 + 0xFF61, 1];
        }
        if (self::isLead($b)) {
            if ($i + 1 >= strlen($data)) {
                return [null, 1];
            }
            $t = ord($data[$i + 1]);
            if (!self::isTrail($t)) {
                return [null, 1];
            }
            self::load();
            $key = ($b << 8) | $t;
            if (!isset(self::$dec[$key])) {
                return [null, 2];
            }
            return [self::$dec[$key], 2];
        }
        return [null, 1];
    }
}
