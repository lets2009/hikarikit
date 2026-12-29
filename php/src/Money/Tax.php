<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Money;

use MileageTechno\HikariKit\Money\ErrorCodes as MoneyErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Money\ErrorCodes as LookCodes;

/**
 * 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない（intdiv と % だけ）。
 *
 * 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は HikariKitMoneyException。
 * 64 ビット版の PHP が前提（PHP_INT_SIZE が 8 でなければ HikariKitMoneyException）。
 * 端数処理 $mode は Rounding の定数（0〜3）。
 */
final class Tax
{
    /** 扱う金額の絶対値の上限（この値未満） */
    public const LIMIT = 1000000000000000;

    private function __construct()
    {
    }

    /** numerator / denominator を端数処理して整数にする（denominator は正） */
    public static function round(int $numerator, int $denominator, int $mode): int
    {
        try {
            self::require64();
            if ($denominator <= 0) {
                throw new HikariKitMoneyException('割る数は正にしてください', MoneyErrorCodes::DENOMINATOR_NOT_POSITIVE);
            }
            if ($numerator === PHP_INT_MIN) {
                throw new HikariKitMoneyException('範囲外です', ComErrorCodes::INT64_MIN);
            }
            $a = abs($numerator); // PHP_INT_MIN 以外は int のまま
            $q = intdiv($a, $denominator);
            $r = $a % $denominator;
            switch ($mode) {
                case Rounding::DOWN:
                    $up = false;
                    break;
                case Rounding::UP:
                    $up = $r > 0;
                    break;
                case Rounding::HALF_UP:
                    $up = $r >= $denominator - $r; // 2r >= d（桁あふれしない書き方）
                    break;
                case Rounding::HALF_EVEN:
                    $up = $r > $denominator - $r || ($r === $denominator - $r && $q % 2 === 1);
                    break;
                default:
                    throw new HikariKitMoneyException('端数処理の番号が不正です: ' . $mode, ComErrorCodes::BAD_ENUM);
            }
            $v = $up ? $q + 1 : $q;
            return $numerator < 0 ? -$v : $v;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_ROUND, [$numerator, $denominator, $mode]);
        }
    }

    /** 税抜金額の消費税（外税）。税込は net ＋ 戻り値 */
    public static function taxOfNet(int $net, int $rate, int $mode): int
    {
        try {
            self::require64();
            self::checkAmount($net);
            self::checkRate($rate);
            return self::round($net * $rate, 100, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_TAX_OF_NET, [$net, $rate, $mode]);
        }
    }

    /** 税抜 → 税込 */
    public static function grossOfNet(int $net, int $rate, int $mode): int
    {
        try {
            return $net + self::taxOfNet($net, $rate, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_GROSS_OF_NET, [$net, $rate, $mode]);
        }
    }

    /** 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値 */
    public static function taxInGross(int $gross, int $rate, int $mode): int
    {
        try {
            self::require64();
            self::checkAmount($gross);
            self::checkRate($rate);
            return self::round($gross * $rate, 100 + $rate, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_TAX_IN_GROSS, [$gross, $rate, $mode]);
        }
    }

    /** 税込 → 税抜 */
    public static function netOfGross(int $gross, int $rate, int $mode): int
    {
        try {
            return $gross - self::taxInGross($gross, $rate, $mode);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_NET_OF_GROSS, [$gross, $rate, $mode]);
        }
    }

    /**
     * インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
     *
     * @param InvoiceLine[] $lines     明細（税率と金額）
     * @param bool          $inclusive true なら明細の金額は税込、false なら税抜
     * @return RateTotal[] 税率の大きい順の合計（10% → 8% → …）
     */
    public static function invoice(array $lines, bool $inclusive, int $mode): array
    {
        try {
            self::require64();
            $totals = [];
            foreach ($lines as $l) {
                self::checkAmount($l->amount());
                self::checkRate($l->rate());
                // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
                $totals[$l->rate()] = ($totals[$l->rate()] ?? 0) + $l->amount();
            }
            krsort($totals, SORT_NUMERIC);
            $out = [];
            foreach ($totals as $rate => $t) {
                $rate = (int) $rate;
                if ($inclusive) {
                    $tax = self::taxInGross($t, $rate, $mode);
                    $out[] = new RateTotal($rate, $t - $tax, $tax, $t);
                } else {
                    $tax = self::taxOfNet($t, $rate, $mode);
                    $out[] = new RateTotal($rate, $t, $tax, $t + $tax);
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TAX_INVOICE, [$lines, $inclusive, $mode]);
        }
    }

    private static function require64(): void
    {
        if (PHP_INT_SIZE !== 8) {
            throw new HikariKitMoneyException('64 ビット版の PHP が必要です（PHP_INT_SIZE=' . PHP_INT_SIZE . '）', MoneyErrorCodes::AMOUNT_OUT_OF_RANGE);
        }
    }

    private static function checkAmount(int $a): void
    {
        if ($a <= -self::LIMIT || $a >= self::LIMIT) {
            throw new HikariKitMoneyException('金額が範囲外です（絶対値 1,000 兆円未満）', MoneyErrorCodes::AMOUNT_OUT_OF_RANGE);
        }
    }

    private static function checkRate(int $rate): void
    {
        if ($rate < 0 || $rate > 100) {
            throw new HikariKitMoneyException('税率が範囲外です（0〜100）', MoneyErrorCodes::RATE_OUT_OF_RANGE);
        }
    }
}
