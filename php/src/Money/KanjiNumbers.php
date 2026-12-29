<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

use MileageTechno\HikariKit\Money\ErrorCodes as MoneyErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Money\ErrorCodes as LookCodes;

/**
 * 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
 *
 * - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
 * - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
 */
final class KanjiNumbers
{
    private const MAX = 10000000000000000;
    private const DIGITS = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
    private const DAIJI_DIGITS = ['〇', '壱', '弐', '参', '四', '五', '六', '七', '八', '九'];
    private const GROUP_UNITS = ['', '万', '億', '兆'];

    private function __construct()
    {
    }

    /** 漢数字。0 は「零」 */
    public static function toKanji(int $n): string
    {
        try {
            return self::build($n, false);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_NUMBERS_TO_KANJI, [$n]);
        }
    }

    /** 大字（壱 弐 参 拾）。0 は「零」 */
    public static function toDaiji(int $n): string
    {
        try {
            return self::build($n, true);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_NUMBERS_TO_DAIJI, [$n]);
        }
    }

    /** 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上） */
    public static function receiptAmount(int $n): string
    {
        try {
            if ($n <= 0 || $n >= self::MAX) {
                throw new HikariKitMoneyException('金額が範囲外です（1 以上 1 京未満）', MoneyErrorCodes::RECEIPT_AMOUNT_OUT_OF_RANGE);
            }
            return '金' . self::toDaiji($n) . '円也';
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, [$n]);
        }
    }

    /** 3 桁区切り（-1234567 → -1,234,567） */
    public static function withCommas(int $n): string
    {
        try {
            if ($n === PHP_INT_MIN) {
                throw new HikariKitMoneyException('範囲外です', ComErrorCodes::INT64_MIN);
            }
            $s = (string) abs($n);
            $len = strlen($s);
            $first = $len % 3 === 0 ? 3 : $len % 3;
            $out = substr($s, 0, $first);
            for ($i = $first; $i < $len; $i += 3) {
                $out .= ',' . substr($s, $i, 3);
            }
            return ($n < 0 ? '-' : '') . $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_NUMBERS_WITH_COMMAS, [$n]);
        }
    }

    private static function build(int $n, bool $daiji): string
    {
        if (PHP_INT_SIZE !== 8) {
            throw new HikariKitMoneyException('64 ビット版の PHP が必要です（PHP_INT_SIZE=' . PHP_INT_SIZE . '）', MoneyErrorCodes::KANJI_OUT_OF_RANGE);
        }
        if ($n < 0 || $n >= self::MAX) {
            throw new HikariKitMoneyException('範囲外です（0 以上 1 京未満）', MoneyErrorCodes::KANJI_OUT_OF_RANGE);
        }
        if ($n === 0) {
            return '零';
        }
        $pow = [1, 10000, 100000000, 1000000000000];
        $vals = [1000, 100, 10, 1];
        $units = ['千', '百', '十', ''];
        $digits = $daiji ? self::DAIJI_DIGITS : self::DIGITS;
        $out = '';
        for ($gi = 3; $gi >= 0; $gi--) {
            $g = intdiv($n, $pow[$gi]) % 10000;
            if ($g === 0) {
                continue;
            }
            for ($k = 0; $k < 4; $k++) {
                $d = intdiv($g, $vals[$k]) % 10;
                if ($d === 0) {
                    continue;
                }
                if (!($d === 1 && $k < 3 && !$daiji)) {
                    $out .= $digits[$d];
                }
                $out .= ($daiji && $k === 2) ? '拾' : $units[$k];
            }
            $out .= self::GROUP_UNITS[$gi];
        }
        return $out;
    }
}
