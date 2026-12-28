<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\TextCheck;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Encoding\Cp932;
use MileageTechno\HikariKit\TextCheck\ErrorCodes as TextCheckErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;

/**
 * 文字の検査・文字の整え（docs/text-check.md）の内部の部品。文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。
 * 言語の文字クラス・地域設定・浮動小数点は使わない。依存: Encoding（CP932 の表。検査の 3 関数だけ）。
 *
 * @internal
 */
final class Util
{
    const SPACE_FULL = 0x3000;
    const SPACE_HALF = 0x20;
    const BOM = "\u{FEFF}";

    private function __construct()
    {
    }

    /** @return array<int, bool> */
    public static function wsSpaces(): array
    {
        return [0x20 => true, 0x3000 => true, 0xA0 => true, 0x09 => true];
    }

    /** @return array<int, bool> */
    public static function wsAll(): array
    {
        $a = [0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000];
        $m = [];
        foreach (array_merge($a, range(0x2000, 0x200A)) as $o) {
            $m[$o] = true;
        }
        return $m;
    }

    public static function isInvisible(int $o): bool
    {
        return $o === 0xAD || $o === 0x061C || $o === 0x180E || $o === 0xFEFF || ($o >= 0x200B && $o <= 0x200F)
            || ($o >= 0x202A && $o <= 0x202E) || ($o >= 0x2060 && $o <= 0x2064) || ($o >= 0x2066 && $o <= 0x206F);
    }

    public static function zkana(int $o): bool
    {
        return ($o >= 0x30A1 && $o <= 0x30FA) || ($o >= 0x30FC && $o <= 0x30FE);      // ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない）
    }

    public static function hkana(int $o): bool
    {
        return $o >= 0xFF66 && $o <= 0xFF9F;                                           // ｦ〜ﾟ（ｰ ﾞ ﾟ を含む）
    }

    public static function hira(int $o): bool
    {
        return ($o >= 0x3041 && $o <= 0x3096) || $o === 0x309D || $o === 0x309E || $o === 0x30FC;   // ぁ〜ゖ・ゝ・ゞ・ー
    }

    public static function flagsOk(int $flags, int $mx): void
    {
        if ($flags < 0 || $flags > $mx) {
            throw Err::invalid(null, 'flags が不正です', TextCheckErrorCodes::BAD_FLAGS);
        }
    }

    public static function alnumCh(int $o, int $width, bool $letters): bool
    {
        $half = ($o >= 0x30 && $o <= 0x39) || ($letters && (($o >= 0x41 && $o <= 0x5A) || ($o >= 0x61 && $o <= 0x7A)));
        $full = ($o >= 0xFF10 && $o <= 0xFF19) || ($letters && (($o >= 0xFF21 && $o <= 0xFF3A) || ($o >= 0xFF41 && $o <= 0xFF5A)));
        if ($width === 0) {
            return $half;
        }
        if ($width === 1) {
            return $full;
        }
        return $half || $full;
    }

    /** CP932 の 2 バイトのコード（無い・1 バイト文字は null）。 */
    public static function code(int $o): ?int
    {
        $b = Cp932::encodeChar($o);
        if ($b === null || strlen($b) !== 2) {
            return null;
        }
        return (ord($b[0]) << 8) | ord($b[1]);
    }

    public static function level(int $o): int
    {
        if ($o < 0x80 || ($o >= 0xFF61 && $o <= 0xFF9F)) {
            return 0;
        }
        $code = self::code($o);
        if ($code === null) {
            return -1;
        }
        $lead = $code >> 8;
        $trail = $code & 0xFF;
        $row = ($lead - ($lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + ($trail >= 0x9F ? 1 : 0);
        if ($row >= 1 && $row <= 8) {
            return 1;
        }
        if ($row >= 16 && $row <= 47) {
            return 2;
        }
        if ($row >= 48 && $row <= 84) {
            return 3;
        }
        return 4;
    }

    public static function isCtl(int $o, int $flags): bool
    {
        if (($flags & 1) !== 0 && ((($o >= 0 && $o <= 0x1F) && $o !== 9 && $o !== 10 && $o !== 13) || $o === 0x7F || ($o >= 0x80 && $o <= 0x9F))) {
            return true;
        }
        if (($flags & 2) !== 0 && ($o === 9 || $o === 10 || $o === 13)) {
            return true;
        }
        if (($flags & 4) !== 0 && self::isInvisible($o)) {
            return true;
        }
        if (($flags & 8) !== 0 && (($o >= 0xE000 && $o <= 0xF8FF) || ($o >= 0xF0000 && $o <= 0xFFFFD) || ($o >= 0x100000 && $o <= 0x10FFFD))) {
            return true;
        }
        return false;
    }

    public static function postalDigits(string $s, int $style): ?string
    {
        if ($style < 0 || $style > 2) {
            throw Err::invalid(null, '形の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        if (strlen($s) === 8 && $s[3] === '-' && ($style === 0 || $style === 2)) {
            $d = substr($s, 0, 3) . substr($s, 4);
        } elseif (strlen($s) === 7 && ($style === 1 || $style === 2)) {
            $d = $s;
        } else {
            return null;
        }
        return preg_match('/\A[0-9]+\z/', $d) === 1 ? $d : null;
    }
}
