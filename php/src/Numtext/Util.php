<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Table;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Numtext\ErrorCodes as NumtextErrorCodes;

/**
 * 数値の読み書き（numtext）の内部の部品。設計書 docs/numtext-design.md・説明書 docs/numtext.md。
 * 依存: Bizcore（端数処理・全角の変換・エラー）だけ。金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。
 *
 * @internal
 */
final class Util
{
    const AMOUNT_LIMIT = 1000000000000000;        // 金額（円）の絶対値はこの値未満（既存の money と同じ）
    const FIXED_LIMIT = 1000000000000000000;      // 固定小数（整数）の絶対値はこの値未満
    const TEXT_MAX = 100;           // 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE）
    const RUN_INT_MAX = 18;         // 数字の並び 1 つの整数部の桁数の上限
    const RUN_FRAC_AMOUNT = 6;      // parse_amount の数字の並び 1 つの小数部の桁数の上限
    const RUN_FRAC_FIXED = 18;      // parse_fixed の小数部の桁数の上限
    /** 数字の並び（桁区切り・小数点あり）。位置の指定つきで使う（\G） */
    const NUM_RE = '/\G(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?/';
    const NUM_FULL_RE = '/\A(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?\z/';

    private function __construct()
    {
    }

    public static function checkMode(int $mode): void
    {
        if ($mode < 0 || $mode > 3) {
            throw Err::invalid(null, '端数処理の番号が不正です', ComErrorCodes::BAD_ENUM);
        }
    }

    public static function checkEnum(int $v, int $n): void
    {
        if ($v < 0 || $v >= $n) {
            throw Err::invalid(null, '番号が不正です', ComErrorCodes::BAD_ENUM);
        }
    }

    /** 全角英数・記号（U+FF01〜U+FF5E）と全角の空白を半角にする。さらに `−`（U+2212）を `-`、`￥`（U+FFE5）を `¥` にする。 */
    public static function toHalf(string $s): string
    {
        return str_replace(['−', '￥'], ['-', '¥'], Table::fullwidthAsciiToHalf($s));
    }

    /** 前（left）・後ろ（right）の空白（半角・全角）を取る */
    public static function strip(string $s, bool $left = true, bool $right = true): string
    {
        $n = strlen($s);
        $i = 0;
        if ($left) {
            while ($i < $n) {
                if ($s[$i] === ' ') {
                    $i++;
                } elseif (Str::sub($s, $i, 3) === "\u{3000}") {
                    $i += 3;
                } else {
                    break;
                }
            }
        }
        if ($right) {
            while ($n > $i) {
                if ($s[$n - 1] === ' ') {
                    $n--;
                } elseif ($n - 3 >= $i && Str::sub($s, $n - 3, 3) === "\u{3000}") {
                    $n -= 3;
                } else {
                    break;
                }
            }
        }
        return Str::sub($s, $i, $n - $i);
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
     * 符号・かっこ・通貨記号・円 を取り除いて [本体, 負か] を返す。読めなければ !PARSE。
     *
     * @return array{0: string, 1: bool}
     */
    public static function stripWrappers(string $text): array
    {
        if (Utf8::length($text) > self::TEXT_MAX) {
            throw Err::parse('文字列が長すぎます', null, NumtextErrorCodes::TEXT_TOO_LONG);
        }
        $t = self::strip(self::toHalf($text));
        $signs = [];
        if (self::startsWith($t, '(') && self::endsWith($t, ')') && strlen($t) >= 2) {
            $signs[] = '(';
            $t = self::strip(Str::sub($t, 1, strlen($t) - 2));
        }
        $t = self::takeSign($t, $signs);
        $cur = false;
        if (self::startsWith($t, '¥')) {
            $cur = true;
            $t = self::strip(Str::sub($t, 2), true, false);
        }
        $t = self::takeSign($t, $signs);
        if (self::endsWith($t, '円')) {
            if ($cur) {
                throw Err::parse('¥ と 円 が両方あります', null, NumtextErrorCodes::CURRENCY_MARK_CONFLICT);
            }
            $t = self::strip(Str::sub($t, 0, strlen($t) - 3), false, true);
        }
        if (count($signs) > 1) {
            throw Err::parse('符号が 2 つあります', null, NumtextErrorCodes::TOO_MANY_SIGNS);
        }
        $neg = count($signs) > 0 && in_array($signs[0], ['(', '-', '▲', '△'], true);
        return [$t, $neg];
    }

    /** @param string[] $signs */
    private static function takeSign(string $t, array &$signs): string
    {
        foreach (['-', '+', '▲', '△'] as $sg) {
            if ($t !== '' && self::startsWith($t, $sg)) {
                $signs[] = $sg;
                return self::strip(Str::sub($t, strlen($sg)), true, false);
            }
        }
        return $t;
    }

    /**
     * 数字の並び（桁区切り・小数点あり）→ [整数部と小数部をつなげた整数, 小数部の桁数]。桁数の上限超過は $flag に記録（あとで !RANGE）。
     *
     * @return array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int}
     */
    public static function numValue(string $matched, int $fracMax, bool &$flag): array
    {
        $s = str_replace(',', '', $matched);
        $dot = strpos($s, '.');
        $ip = $dot === false ? $s : Str::sub($s, 0, $dot);
        $fp = $dot === false ? '' : Str::sub($s, $dot + 1);
        if (strlen($ip) > self::RUN_INT_MAX || strlen($fp) > $fracMax) {
            $flag = true;
            return [0, 0];
        }
        return [N::ofDigits($ip . $fp), strlen($fp)];
    }

    /** 整数の文字列を 3 桁区切りにする（`1234567` → `1,234,567`）。非負の整数の文字列 */
    public static function commas(string $digits): string
    {
        $n = strlen($digits);
        $out = '';
        for ($i = 0; $i < $n; $i++) {
            if ($i > 0 && ($n - $i) % 3 === 0) {
                $out .= ',';
            }
            $out .= $digits[$i];
        }
        return $out;
    }
}
