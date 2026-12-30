<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Fixed;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\HikariKitError;
use MileageTechno\HikariKit\Bizcore\Utf8 as U8;
use MileageTechno\HikariKit\Encoding\Cp932;
use MileageTechno\HikariKit\Fixed\ErrorCodes as FixedErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 固定長（説明書_固定長モジュール.md）の内部の部品。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。
 * 依存: Encoding（CP932 の表）。エラーは Bizcore の HikariKitError。
 * 項目の定義（spec）は `名前:位置:長さ:種類` を `,` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
 *
 * @internal
 */
final class Util
{
    const MAX_WIDTH = 100000;       // 幅・レコードの長さの上限（バイト）
    const MAX_FIELDS = 1000;
    const KINDS = ['X', 'M', 'C', '9', 'S'];

    private function __construct()
    {
    }

    public static function w(int $cp, int $other, int $pos): int
    {
        $w = Cp932::charWidth($cp);
        if ($w === null) {
            if ($other === 0) {
                throw Err::invalid((string) $pos, '不正な値です', FixedErrorCodes::CHAR_NOT_IN_CP932);
            }
            return $other;
        }
        return $w;
    }

    public static function otherOk(int $other): void
    {
        if ($other < 0 || $other > 2) {
            throw Err::invalid(null, 'CP932 に無い文字の扱いが不正です', ComErrorCodes::BAD_ENUM);
        }
    }

    public static function widthArg(int $width): void
    {
        if ($width < 0) {
            throw Err::invalid(null, '幅が負です', FixedErrorCodes::BAD_WIDTH);
        }
        if ($width > self::MAX_WIDTH) {
            throw Err::range('幅が大きすぎます', FixedErrorCodes::WIDTH_TOO_LARGE);
        }
    }

    /** @param int[] $cps */
    public static function byteLength(array $cps, int $other): int
    {
        $t = 0;
        foreach ($cps as $i => $c) {
            $t += self::w($c, $other, $i);
        }
        return $t;
    }

    /**
     * @param int[] $cps
     * @return int[]
     */
    public static function truncate(array $cps, int $width, int $other): array
    {
        $tot = 0;
        foreach ($cps as $i => $c) {
            $w = self::w($c, $other, $i);
            if ($tot + $w > $width) {
                return array_slice($cps, 0, $i);
            }
            $tot += $w;
        }
        return $cps;
    }

    /**
     * 行 → CP932 のバイト列。CP932 に無い文字は !INVALID@位置
     */
    public static function lineBytes(string $line): string
    {
        $out = '';
        foreach (U8::cps($line) as $i => $c) {
            $b = Cp932::encodeChar($c);
            if ($b === null) {
                throw Err::invalid((string) $i, '不正な値です', FixedErrorCodes::CHAR_NOT_IN_CP932);
            }
            $out .= $b;
        }
        return $out;
    }

    /**
     * spec → [[名前, 位置(1 始まり), 長さ, 種類], …]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。
     *
     * @return array<int, array{0: string, 1: int, 2: int, 3: string}>
     */
    public static function parseSpec(string $spec): array
    {
        if ($spec === '') {
            throw Err::invalid('1', '不正な値です', FixedErrorCodes::SPEC_EMPTY);
        }
        $items = explode(',', $spec);
        if (count($items) > self::MAX_FIELDS) {
            throw Err::range('項目が多すぎます', FixedErrorCodes::TOO_MANY_FIELDS);
        }
        $out = [];
        $names = [];
        foreach ($items as $idx => $it) {
            $n = $idx + 1;
            $p = explode(':', $it);
            if (count($p) !== 4 || preg_match('/\A[A-Za-z_][A-Za-z0-9_]*\z/', $p[0]) !== 1 || !in_array($p[3], self::KINDS, true)) {
                throw Err::invalid((string) $n, '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
            }
            foreach ([$p[1], $p[2]] as $x) {
                if (preg_match('/\A[0-9]+\z/', $x) !== 1 || strlen($x) > 9) {
                    throw Err::invalid((string) $n, '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
                }
            }
            $pos = (int) $p[1];
            $ln = (int) $p[2];
            if ($pos < 1 || $ln < 1) {
                throw Err::invalid((string) $n, '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
            }
            if ($pos + $ln - 1 > self::MAX_WIDTH) {
                throw Err::range('レコードが長すぎます', FixedErrorCodes::RECORD_TOO_LONG);
            }
            if ($p[3] === 'M' && $ln % 2 !== 0) {
                throw Err::invalid((string) $n, '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
            }
            if ($p[0][0] !== '_') {
                if (isset($names[$p[0]])) {
                    throw Err::invalid((string) $n, '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
                }
                $names[$p[0]] = true;
            }
            $out[] = [$p[0], $pos, $ln, $p[3]];
        }
        $spans = [];
        foreach ($out as $i => $f) {
            $spans[] = [$f[1], $f[1] + $f[2] - 1, $i + 1];
        }
        usort($spans, function ($a, $b) {
            return [$a[0], $a[1], $a[2]] <=> [$b[0], $b[1], $b[2]];
        });
        for ($k = 0; $k + 1 < count($spans); $k++) {
            $a = $spans[$k];
            $b = $spans[$k + 1];
            if ($b[0] <= $a[1]) {
                throw Err::invalid((string) max($a[2], $b[2]), '不正な値です', FixedErrorCodes::BAD_FIELD_DEFINITION);
            }
        }
        return $out;
    }

    /** @param array<int, array{0: string, 1: int, 2: int, 3: string}> $fields */
    public static function reclen(array $fields): int
    {
        $m = 0;
        foreach ($fields as $f) {
            $m = max($m, $f[1] + $f[2] - 1);
        }
        return $m;
    }

    /** バイト列 → 値。形が合わなければ !PARSE。 */
    public static function decodeField(string $raw, string $kind): string
    {
        $chars = [];
        $i = 0;
        $n = strlen($raw);
        while ($i < $n) {
            list($c, $len) = Cp932::decodeAt($raw, $i);
            if ($c === null) {
                throw Err::parse('CP932 として読めません', null, FixedErrorCodes::BAD_CP932_BYTES);
            }
            $chars[] = [$c, $len];
            $i += $len;
        }
        if ($kind === 'X' || $kind === 'M' || $kind === 'C') {
            $want = $kind === 'X' ? 1 : ($kind === 'M' ? 2 : 0);
            $cps = [];
            foreach ($chars as $e) {
                if ($want !== 0 && $e[1] !== $want) {
                    throw Err::parse($kind === 'X' ? '半角の項目に全角があります' : '全角の項目に半角があります', null, FixedErrorCodes::FIELD_KIND_MISMATCH);
                }
                $cps[] = $e[0];
            }
            $s = U8::fromCps($cps);
            return $kind === 'M' ? self::rstripFull($s) : rtrim($s, ' ');
        }
        for ($k = 0; $k < $n; $k++) {
            if (ord($raw[$k]) >= 0x80) {
                throw Err::parse('数字の項目に半角英数以外があります', null, FixedErrorCodes::NOT_A_NUMBER);
            }
        }
        $t = $raw;
        if (trim($t, ' ') === '') {
            return '';
        }
        // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
        $neg = false;
        if ($kind === 'S' && ($t[0] === '-' || $t[0] === '+')) {
            $neg = $t[0] === '-';
            $t = substr($t, 1);
        }
        if ($t === '' || preg_match('/\A[0-9]+\z/', $t) !== 1) {
            throw Err::parse('数字の項目が数字ではありません', null, FixedErrorCodes::NOT_A_NUMBER);
        }
        $t = ltrim($t, '0');
        if ($t === '') {
            $t = '0';
        }
        return ($neg && $t !== '0') ? '-' . $t : $t;
    }

    /** 末尾の全角の空白（U+3000）を取る */
    private static function rstripFull(string $s): string
    {
        while (strlen($s) >= 3 && substr($s, -3) === "\u{3000}") {
            $s = substr($s, 0, -3);
        }
        return $s;
    }

    /**
     * レコードのバイト列を項目に切る
     *
     * @return array<int, string[]>
     */
    public static function splitBytes(string $data, string $spec): array
    {
        $fields = self::parseSpec($spec);
        if (strlen($data) !== self::reclen($fields)) {
            throw Err::parse('レコードの長さが定義と違います', null, FixedErrorCodes::RECORD_LENGTH_MISMATCH);
        }
        $out = [];
        foreach ($fields as $f) {
            if ($f[0][0] === '_') {
                continue;
            }
            $out[] = [$f[0], self::decodeField(substr($data, $f[1] - 1, $f[2]), $f[3])];
        }
        return $out;
    }

    /** 値 → ちょうど ln バイト。 */
    public static function encodeField(string $name, string $value, int $ln, string $kind): string
    {
        try {
            $b = self::lineBytes($value);
        } catch (HikariKitError $e) {
            throw Err::invalid($name, '不正な値です', $e->getErrorCode());
        }
        $vlen = U8::length($value);
        if ($kind === 'X') {
            for ($k = 0; $k < strlen($b); $k++) {
                $x = ord($b[$k]);
                if ($x >= 0x80 && !($x >= 0xA1 && $x <= 0xDF)) {
                    throw Err::invalid($name, '不正な値です', FixedErrorCodes::VALUE_KIND_MISMATCH);
                }
            }
            if (strlen($b) !== $vlen) {
                throw Err::invalid($name, '不正な値です', FixedErrorCodes::VALUE_KIND_MISMATCH);
            }
            $pad = ' ';
        } elseif ($kind === 'M') {
            if (strlen($b) !== 2 * $vlen) {
                throw Err::invalid($name, '不正な値です', FixedErrorCodes::VALUE_KIND_MISMATCH);
            }
            $pad = (string) Cp932::encodeChar(0x3000);
        } elseif ($kind === 'C') {
            $pad = ' ';
        } else {
            if ($value === '') {
                return str_repeat(' ', $ln);
            }
            $t = $value;
            $neg = false;
            if ($kind === 'S' && $t[0] === '-') {
                $neg = true;
                $t = substr($t, 1);
            }
            if ($t === '' || preg_match('/\A[0-9]+\z/', $t) !== 1) {
                throw Err::invalid($name, '不正な値です', FixedErrorCodes::VALUE_NOT_A_NUMBER);
            }
            $t = ltrim($t, '0');
            if ($t === '') {
                $t = '0';
            }
            if ($t === '0') {
                $neg = false;
            }
            $digits = ($neg ? '-' : '') . $t;
            if (strlen($digits) > $ln) {
                throw Err::range('桁があふれます', FixedErrorCodes::DIGITS_OVERFLOW);
            }
            return ($neg ? '-' : '') . str_repeat('0', $ln - strlen($digits)) . $t;
        }
        if (strlen($b) > $ln) {
            throw Err::range('項目の長さを超えています', FixedErrorCodes::VALUE_TOO_LONG);
        }
        return $b . str_repeat($pad, intdiv($ln - strlen($b), strlen($pad)));
    }

    /**
     * 項目の表（[[名前, 値], …]）からレコードのバイト列を作る
     *
     * @param array<int, string[]> $table
     */
    public static function joinBytes(string $spec, array $table): string
    {
        \MileageTechno\HikariKit\Bizcore\Table::needColumns($table, 2);
        $fields = self::parseSpec($spec);
        $vals = [];
        foreach ($table as $row) {
            if (array_key_exists($row[0], $vals)) {
                throw Err::invalid($row[0], '不正な値です', FixedErrorCodes::FIELD_NAME_MISMATCH);
            }
            $vals[$row[0]] = $row[1];
        }
        $names = [];
        foreach ($fields as $f) {
            if ($f[0][0] !== '_') {
                $names[$f[0]] = true;
            }
        }
        foreach ($vals as $k => $_) {
            if (!array_key_exists($k, $names)) {
                throw Err::invalid((string) $k, '不正な値です', FixedErrorCodes::FIELD_NAME_MISMATCH);
            }
        }
        $buf = str_repeat(' ', self::reclen($fields));
        foreach ($fields as $f) {
            list($name, $pos, $ln, $kind) = $f;
            if ($name[0] === '_') {
                continue;
            }
            if (!array_key_exists($name, $vals)) {
                throw Err::invalid($name, '不正な値です', FixedErrorCodes::FIELD_NAME_MISMATCH);
            }
            $buf = substr_replace($buf, self::encodeField($name, (string) $vals[$name], $ln, $kind), $pos - 1, $ln);
        }
        return $buf;
    }
}
