<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Allocate;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Allocate\ErrorCodes as AllocateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Allocate\ErrorCodes as LookCodes;

/**
 * 単価×数量・掛け率・値引き・利益率と値入率・原価から売価（allocate.price）。
 * 小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE。形の誤りは !INVALID）。端数処理は一度だけ（結果を分数にしてから丸める）。
 * 途中の積は 64 ビットを超えるが、答えだけを見る（docs/allocate-design.md の 6）。
 */
final class Price
{
    private function __construct()
    {
    }

    /**
     * 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
     * rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
     */
    public static function lineTotal(string $unitPrice, string $quantity, int $rounding): int
    {
        try {
            Util::checkEnum($rounding, 4);
            list($p, $sp) = Util::parseDec($unitPrice);
            list($q, $sq) = Util::parseDec($quantity);
            return (int) Util::amountOk(N::roundDiv(N::mul($p, $q), N::pow10($sp + $sq), $rounding));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_LINE_TOTAL, [$unitPrice, $quantity, $rounding]);
        }
    }

    /** 金額 × 掛け率（%の小数。7 掛けは `70`）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満。 */
    public static function applyRate(int $amount, string $rate, int $rounding): int
    {
        try {
            Util::checkEnum($rounding, 4);
            Arith::checkLongArg($amount);
            list($r, $s) = Util::parseDec($rate);
            if (N::sign($r) < 0) {
                throw Err::invalid(null, '掛け率が負です', AllocateErrorCodes::NEGATIVE_VALUE);
            }
            Util::amountOk($amount);
            return (int) Util::amountOk(N::roundDiv(N::mul($amount, $r), N::mul(100, N::pow10($s)), $rounding));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_APPLY_RATE, [$amount, $rate, $rounding]);
        }
    }

    /**
     * 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
     * kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID。
     */
    public static function discount(int $amount, int $kind, string $value, int $rounding): int
    {
        try {
            Util::checkEnum($kind, 2);
            Util::checkEnum($rounding, 4);
            Arith::checkLongArg($amount);
            list($v, $s) = Util::parseDec($value);
            if ($amount < 0 || N::sign($v) < 0) {
                throw Err::invalid(null, '金額・値が負です', AllocateErrorCodes::NEGATIVE_VALUE);
            }
            $d = null;
            if ($kind === 0) {
                if (N::cmp($v, N::mul(100, N::pow10($s))) > 0) {
                    throw Err::invalid(null, '率が 100 を超えています', AllocateErrorCodes::DISCOUNT_RATE_OVER_100);
                }
            } else {
                if ($s !== 0 || N::cmp($v, $amount) > 0) {
                    throw Err::invalid(null, '値引きの額が不正です', AllocateErrorCodes::DISCOUNT_AMOUNT_INVALID);
                }
                $d = $v;
            }
            Util::amountOk($amount);
            if ($d === null) {
                $d = N::roundDiv(N::mul($amount, $v), N::mul(100, N::pow10($s)), $rounding);
            }
            return (int) N::sub($amount, $d);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_DISCOUNT, [$amount, $kind, $value, $rounding]);
        }
    }

    /** 利益率（%）→ 値入率（%）。`値入率 = 利益率 ÷ (100 − 利益率) × 100`。利益率 100 以上は !INVALID（負は可）。結果は小数点以下 scale 桁（0〜9）の文字列。 */
    public static function marginToMarkup(string $margin, int $scale, int $rounding): string
    {
        try {
            Util::checkEnum($rounding, 4);
            list($m, $s) = Util::parseDec($margin);
            $one = N::mul(100, N::pow10($s));
            if ($scale < 0 || $scale > 9 || N::cmp($m, $one) >= 0) {
                throw Err::invalid(null, '桁数・利益率が不正です', AllocateErrorCodes::MARGIN_INVALID);
            }
            return Util::fmtDecChecked(N::roundDiv(N::mul(N::mul(100, $m), N::pow10($scale)), N::sub($one, $m), $rounding), $scale);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_MARGIN_TO_MARKUP, [$margin, $scale, $rounding]);
        }
    }

    /** 値入率（%）→ 利益率（%）。`利益率 = 値入率 ÷ (100 + 値入率) × 100`。値入率が −100 以下は !INVALID。 */
    public static function markupToMargin(string $markup, int $scale, int $rounding): string
    {
        try {
            Util::checkEnum($rounding, 4);
            list($u, $s) = Util::parseDec($markup);
            $one = N::mul(100, N::pow10($s));
            if ($scale < 0 || $scale > 9 || N::sign(N::add($one, $u)) <= 0) {
                throw Err::invalid(null, '桁数・値入率が不正です', AllocateErrorCodes::MARKUP_INVALID);
            }
            return Util::fmtDecChecked(N::roundDiv(N::mul(N::mul(100, $u), N::pow10($scale)), N::add($one, $u), $rounding), $scale);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_MARKUP_TO_MARGIN, [$markup, $scale, $rounding]);
        }
    }

    /**
     * 原価 → 売価。kind 0 利益率: `売価 = 原価 ÷ (1 − 率)`（率 100 以上は !INVALID）。
     * kind 1 値入率: `売価 = 原価 × (1 + 率)`（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満。
     */
    public static function priceFromCost(int $cost, int $kind, string $percent, int $rounding): int
    {
        try {
            Util::checkEnum($kind, 2);
            Util::checkEnum($rounding, 4);
            Arith::checkLongArg($cost);
            list($p, $s) = Util::parseDec($percent);
            $one = N::mul(100, N::pow10($s));
            if ($cost < 0) {
                throw Err::invalid(null, '原価が負です', AllocateErrorCodes::NEGATIVE_VALUE);
            }
            if ($kind === 0 && N::cmp($p, $one) >= 0) {
                throw Err::invalid(null, '利益率が 100 以上です', AllocateErrorCodes::MARGIN_INVALID);
            }
            if ($kind === 1 && N::sign(N::add($one, $p)) <= 0) {
                throw Err::invalid(null, '値入率が −100 以下です', AllocateErrorCodes::MARKUP_INVALID);
            }
            Util::amountOk($cost);
            if ($kind === 0) {
                $v = N::roundDiv(N::mul($cost, $one), N::sub($one, $p), $rounding);
            } else {
                $v = N::roundDiv(N::mul($cost, N::add($one, $p)), $one, $rounding);
            }
            return (int) Util::amountOk($v);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PRICE_PRICE_FROM_COST, [$cost, $kind, $percent, $rounding]);
        }
    }
}
