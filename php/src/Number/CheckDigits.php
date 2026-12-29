<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number;

use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Number\ErrorCodes as NumberErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Number\ErrorCodes as LookCodes;

/**
 * 番号の検査用数字（チェックデジット）。
 *
 * isValid* は形式の検査だけを行う（実在する番号かどうかは分からない）。
 * 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
 * 必要なら先に normalize() を通す。
 *
 * *CheckDigit は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
 * 不正な入力（null を含む）は HikariKitNumberException。
 *
 * null の扱い: isValid* は false、normalize は null を返し、*CheckDigit は例外。
 * 不正な UTF-8: isValid* は false（数字以外を含むため）。*CheckDigit は例外。
 * normalize は HikariKitNumberException（Java 版は文字列が常に正しい前提のため、PHP 版だけの決め）。
 * 文字列以外（int など）を渡すと strict_types により TypeError になる。
 */
final class CheckDigits
{
    private function __construct()
    {
    }

    // ---- 個人番号（マイナンバー） ------------------------------------------

    /**
     * 個人番号の検査用数字（番号法施行令 第 8 条）。
     *
     * @param string|null $body 先頭 11 桁
     * @throws HikariKitNumberException
     */
    public static function myNumberCheckDigit(?string $body): int
    {
        try {
            self::requireDigits($body, 11, '個人番号の先頭 11 桁');
            $sum = 0;
            for ($n = 1; $n <= 11; $n++) {
                $p = (int) $body[11 - $n];
                $q = $n <= 6 ? $n + 1 : $n - 5;
                $sum += $p * $q;
            }
            $r = $sum % 11;
            return $r <= 1 ? 0 : 11 - $r;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, [$body]);
        }
    }

    /** 個人番号（12 桁）として正しいか */
    public static function isValidMyNumber(?string $s): bool
    {
        return self::isDigits($s, 12) && self::myNumberCheckDigit(substr($s, 0, 11)) === (int) $s[11];
    }

    // ---- 法人番号 -----------------------------------------------------------

    /**
     * 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
     *
     * @param string|null $body 基礎番号 12 桁
     * @throws HikariKitNumberException
     */
    public static function corporateNumberCheckDigit(?string $body): int
    {
        try {
            self::requireDigits($body, 12, '法人番号の基礎番号 12 桁');
            $sum = 0;
            for ($n = 1; $n <= 12; $n++) {
                $p = (int) $body[12 - $n];
                $sum += $p * ($n % 2 === 1 ? 1 : 2);
            }
            return 9 - $sum % 9;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, [$body]);
        }
    }

    /** 法人番号（13 桁）として正しいか */
    public static function isValidCorporateNumber(?string $s): bool
    {
        return self::isDigits($s, 13) && self::corporateNumberCheckDigit(substr($s, 1)) === (int) $s[0];
    }

    /** 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ */
    public static function isValidInvoiceNumber(?string $s): bool
    {
        return $s !== null && strlen($s) === 14 && $s[0] === 'T' && self::isValidCorporateNumber(substr($s, 1));
    }

    // ---- GTIN（JAN など） ----------------------------------------------------

    /**
     * GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
     *
     * @param string|null $body 検査用数字を除いた 7・11・12・13 桁
     * @throws HikariKitNumberException
     */
    public static function gtinCheckDigit(?string $body): int
    {
        try {
            self::requireDigits($body, -1, 'GTIN');
            $len = strlen($body);
            if ($len !== 7 && $len !== 11 && $len !== 12 && $len !== 13) {
                throw new HikariKitNumberException('GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）', NumberErrorCodes::BAD_GTIN_LENGTH);
            }
            $sum = 0;
            for ($n = 1; $n <= $len; $n++) {
                $p = (int) $body[$len - $n];
                $sum += $p * ($n % 2 === 1 ? 3 : 1);
            }
            return (10 - $sum % 10) % 10;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, [$body]);
        }
    }

    /** GTIN（8・12・13・14 桁）として正しいか */
    public static function isValidGtin(?string $s): bool
    {
        if (!self::isDigits($s, -1)) {
            return false;
        }
        $len = strlen($s);
        if ($len !== 8 && $len !== 12 && $len !== 13 && $len !== 14) {
            return false;
        }
        return self::gtinCheckDigit(substr($s, 0, $len - 1)) === (int) $s[$len - 1];
    }

    // ---- Luhn ---------------------------------------------------------------

    /**
     * Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
     *
     * @throws HikariKitNumberException
     */
    public static function luhnCheckDigit(?string $body): int
    {
        try {
            self::requireDigits($body, -1, 'Luhn');
            $len = strlen($body);
            $sum = 0;
            for ($n = 1; $n <= $len; $n++) {
                $x = (int) $body[$len - $n];
                if ($n % 2 === 1) {
                    $x *= 2;
                    if ($x > 9) {
                        $x -= 9;
                    }
                }
                $sum += $x;
            }
            return (10 - $sum % 10) % 10;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, [$body]);
        }
    }

    /** Luhn で正しいか（2 桁以上） */
    public static function isValidLuhn(?string $s): bool
    {
        if (!self::isDigits($s, -1) || strlen($s) < 2) {
            return false;
        }
        return self::luhnCheckDigit(substr($s, 0, -1)) === (int) $s[strlen($s) - 1];
    }

    // ---- 正規化 ---------------------------------------------------------------

    /**
     * 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null。
     *
     * @throws HikariKitNumberException 不正な UTF-8 のとき
     */
    public static function normalize(?string $s): ?string
    {
        if ($s === null) {
            return null;
        }
        if (!self::isUtf8($s)) {
            throw new HikariKitNumberException('不正な UTF-8 です', ComErrorCodes::INVALID_UTF8);
        }
        return strtr($s, self::normalizeMap());
    }

    // ---- 内部（PhoneNumbers からも使う） -----------------------------------------

    /**
     * 正規化の置換表。UTF-8 は自己同期するので、文字の途中で一致することはない。
     *
     * @internal
     * @return array<string,string>
     */
    private static function normalizeMap(): array
    {
        static $map = null;
        if ($map === null) {
            $map = [];
            foreach ([' ', '　', '-', '‐', '−', 'ー', '－', '―'] as $c) {
                $map[$c] = '';
            }
            foreach ([['０', '0', 10], ['Ａ', 'A', 26], ['ａ', 'a', 26]] as $r) {
                $half = ord($r[1]);
                // 全角は U+FF10 / FF21 / FF41 から。半角との差は 0xFEE0
                for ($i = 0; $i < $r[2]; $i++) {
                    $map[self::codepointToUtf8($half + 0xFEE0 + $i)] = chr($half + $i);
                }
            }
        }
        return $map;
    }

    /** @internal */
    public static function codepointToUtf8(int $cp): string
    {
        // 全角英数・記号（U+FF00 台）だけを扱う
        return chr(0xE0 | ($cp >> 12)) . chr(0x80 | (($cp >> 6) & 0x3F)) . chr(0x80 | ($cp & 0x3F));
    }

    /** @internal 厳密な UTF-8 か */
    public static function isUtf8(string $s): bool
    {
        return preg_match('//u', $s) === 1;
    }

    /** 半角数字だけで、len 桁（len<0 なら 1 桁以上） */
    private static function isDigits(?string $s, int $len): bool
    {
        if ($s === null || $s === '' || ($len >= 0 && strlen($s) !== $len)) {
            return false;
        }
        return preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /** @throws HikariKitNumberException */
    private static function requireDigits(?string $s, int $len, string $what): void
    {
        if (!self::isDigits($s, $len)) {
            throw new HikariKitNumberException(
                $what . 'は半角数字' . ($len >= 0 ? $len . ' 桁' : '') . 'で指定してください'
            , NumberErrorCodes::BAD_DIGITS);
        }
    }
}
