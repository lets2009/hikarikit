<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Allocate;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Decimal;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\Allocate\ErrorCodes as AllocateErrorCodes;

/**
 * allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。
 *
 * @internal
 */
final class Util
{
    const AMOUNT_LIMIT = 1000000000000000;       // 金額（円）の絶対値はこの値未満（既存の money と同じ）
    const FIXED_LIMIT = 1000000000000000000;     // 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満
    const LIST_MAX = 1000;                       // 一覧・表の行数の上限

    private function __construct()
    {
    }

    /** 列挙の番号（0〜n−1）。外は !INVALID。 */
    public static function checkEnum(int $v, int $n): int
    {
        if ($v < 0 || $v >= $n) {
            throw Err::invalid(null, '番号が不正です', ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    /**
     * long の一覧の要素の −2^63 は !INVALID。
     *
     * @param int[] $xs
     * @return int[]
     */
    public static function checkLongs(array $xs): array
    {
        foreach ($xs as $x) {
            Arith::checkLongArg($x);
        }
        return $xs;
    }

    /**
     * 一覧・表の件数の上限（1000）。超えたら !RANGE。
     *
     * @param array<int, mixed> $xs
     * @return array<int, mixed>
     */
    public static function needItems(array $xs): array
    {
        if (count($xs) > self::LIST_MAX) {
            throw Err::range('件数が多すぎます（' . self::LIST_MAX . ' 件まで）', BizcoreErrorCodes::TOO_MANY_ITEMS);
        }
        return $xs;
    }

    /**
     * 小数の文字列 → [符号つきの整数, 小数点以下の桁数]（整数は int か Big）。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE。
     *
     * @return array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int}
     */
    public static function parseDec(string $s, int $maxDigits = 18, int $maxFrac = 9): array
    {
        list($v, $frac) = Decimal::parseDecimalPartsBig($s);
        $digits = strlen($s) - (strncmp($s, '-', 1) === 0 ? 1 : 0) - (strpos($s, '.') !== false ? 1 : 0);
        if ($frac > $maxFrac || $digits > $maxDigits) {
            throw Err::range('桁数が多すぎます', BizcoreErrorCodes::DECIMAL_TOO_LONG);
        }
        return [$v, $frac];
    }

    /**
     * @param string[] $items
     * @return array<int, array{0: int|\MileageTechno\HikariKit\Bizcore\Big, 1: int}>
     */
    public static function parseDecList(array $items, int $maxDigits = 18, int $maxFrac = 9): array
    {
        self::needItems($items);
        $out = [];
        foreach ($items as $x) {
            $out[] = self::parseDec($x, $maxDigits, $maxFrac);
        }
        return $out;
    }

    /**
     * 金額（円）の絶対値が 10^15 未満か。外は !RANGE。
     *
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $a
     * @return int|\MileageTechno\HikariKit\Bizcore\Big
     */
    public static function amountOk($a)
    {
        if (N::cmp(N::abs($a), self::AMOUNT_LIMIT) >= 0) {
            throw Err::range('金額が範囲の外です', AllocateErrorCodes::AMOUNT_OUT_OF_RANGE);
        }
        return $a;
    }

    /**
     * 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）。
     *
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $u
     */
    public static function fmtDecChecked($u, int $scale): string
    {
        if (N::cmp(N::abs($u), self::FIXED_LIMIT) >= 0) {
            throw Err::range('結果が範囲の外です', AllocateErrorCodes::RESULT_OUT_OF_RANGE);
        }
        return Decimal::formatDecimal($u, $scale);
    }
}
