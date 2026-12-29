<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Allocate;

use MileageTechno\HikariKit\Bizcore\Decimal;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Allocate\ErrorCodes as AllocateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Allocate\ErrorCodes as LookCodes;

/**
 * 加重平均の単価・在庫単価（移動平均法・総平均法）（allocate.average）。
 * 根拠: 法人税法施行令 第 28 条（総平均法・移動平均法）。単価の端数処理を決めた条文は無く、引数で受ける。
 * 数量は小数点以下 3 桁まで（内部は 1000 倍の整数）。
 */
final class Average
{
    const QTY_SCALE = 3;          // 在庫の数量は小数点以下 3 桁まで

    private function __construct()
    {
    }

    /** @return int|\MileageTechno\HikariKit\Bizcore\Big */
    private static function qty(string $cell)
    {
        list($q, $s) = Util::parseDec($cell);
        if ($s > self::QTY_SCALE) {
            throw Err::invalid(null, '数量は小数点以下 3 桁までです', AllocateErrorCodes::QTY_TOO_MANY_DECIMALS);
        }
        $q = N::mul($q, N::pow10(self::QTY_SCALE - $s));
        if (N::sign($q) < 0) {
            throw Err::invalid(null, '数量が負です', AllocateErrorCodes::NEGATIVE_VALUE);
        }
        return $q;
    }

    /** @return int|\MileageTechno\HikariKit\Bizcore\Big */
    private static function amt(string $cell)
    {
        list($a, $s) = Util::parseDec($cell);
        if ($s !== 0 || N::sign($a) < 0) {
            throw Err::invalid(null, '金額は 0 以上の整数です', AllocateErrorCodes::AMOUNT_NOT_NONNEG_INTEGER);
        }
        return $a;
    }

    /**
     * 表の行 → [[種類, 数量×1000, 金額], …]。形の誤りは !INVALID。
     *
     * @param array<int, string[]> $rows
     * @return array<int, array{0: string, 1: int|\MileageTechno\HikariKit\Bizcore\Big, 2: int|\MileageTechno\HikariKit\Bizcore\Big}>
     */
    private static function rows(array $rows, bool $onlyIn): array
    {
        if (count($rows) === 0) {
            throw Err::invalid(null, '表が空です', AllocateErrorCodes::TABLE_EMPTY);
        }
        $out = [];
        foreach ($rows as $r) {
            if (count($r) === 3 && $r[0] === 'I') {
                $q = self::qty($r[1]);
                $a = self::amt($r[2]);
                if (N::sign($q) <= 0) {
                    throw Err::invalid(null, '数量が 0 以下です', AllocateErrorCodes::QTY_NOT_POSITIVE);
                }
                $out[] = ['I', $q, $a];
            } elseif (count($r) === 2 && $r[0] === 'O' && !$onlyIn) {
                $q = self::qty($r[1]);
                if (N::sign($q) <= 0) {
                    throw Err::invalid(null, '数量が 0 以下です', AllocateErrorCodes::QTY_NOT_POSITIVE);
                }
                $out[] = ['O', $q, 0];
            } else {
                throw Err::invalid(null, '受払の行の形が不正です', AllocateErrorCodes::BAD_LEDGER_ROW);
            }
        }
        return $out;
    }

    /**
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $a
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $q
     * @return int|\MileageTechno\HikariKit\Bizcore\Big
     */
    private static function price($a, $q, int $ps, int $mode)
    {
        return N::sign($q) > 0 ? N::roundDiv(N::mul($a, N::pow10($ps + self::QTY_SCALE)), $q, $mode) : 0;
    }

    /**
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $qOut
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $qAll
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $aAll
     * @param int|\MileageTechno\HikariKit\Bizcore\Big $price
     * @return int|\MileageTechno\HikariKit\Bizcore\Big
     */
    private static function pay($qOut, $qAll, $aAll, $price, int $ps, int $mode)
    {
        if (N::eq($qOut, $qAll)) {
            return $aAll;
        }
        return N::min($aAll, N::roundDiv(N::mul($qOut, $price), N::pow10($ps + self::QTY_SCALE), $mode));
    }

    /**
     * `Σ(単価×数量) ÷ Σ数量`。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
     * 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）。
     *
     * @param string[] $prices
     * @param string[] $quantities
     */
    public static function weighted(array $prices, array $quantities, int $scale, int $rounding): string
    {
        try {
            Util::checkEnum($rounding, 4);
            $pr = Util::parseDecList($prices, 12, 6);
            $qs = Util::parseDecList($quantities, 12, 6);
            if (count($pr) === 0 || count($pr) !== count($qs) || $scale < 0 || $scale > 6) {
                throw Err::invalid(null, '件数・桁数が不正です', AllocateErrorCodes::WEIGHTED_ARGS_INVALID);
            }
            $neg = false;
            $sp = 0;
            $sq = 0;
            foreach ($pr as $p) {
                $neg = $neg || N::sign($p[0]) < 0;
                $sp = max($sp, $p[1]);
            }
            foreach ($qs as $q) {
                $neg = $neg || N::sign($q[0]) < 0;
                $sq = max($sq, $q[1]);
            }
            if ($neg) {
                throw Err::invalid(null, '負の単価・数量です', AllocateErrorCodes::NEGATIVE_VALUE);
            }
            $P = [];
            $Q = [];
            foreach ($pr as $p) {
                $P[] = N::mul($p[0], N::pow10($sp - $p[1]));
            }
            foreach ($qs as $q) {
                $Q[] = N::mul($q[0], N::pow10($sq - $q[1]));
            }
            $sumQ = N::sum($Q);
            if (N::sign($sumQ) === 0) {
                throw Err::invalid(null, '数量の合計が 0 です', AllocateErrorCodes::QTY_TOTAL_ZERO);
            }
            $num = 0;
            foreach ($P as $i => $p) {
                $num = N::add($num, N::mul($p, $Q[$i]));
            }
            return Util::fmtDecChecked(N::roundDiv(N::mul($num, N::pow10($scale)), N::mul($sumQ, N::pow10($sp)), $rounding), $scale);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AVERAGE_WEIGHTED, [$prices, $quantities, $scale, $rounding]);
        }
    }

    /**
     * 移動平均法の在庫の推移。rows は ["I", 数量, 受入金額]（受入）と ["O", 数量]（払出）の表。
     * 結果の各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE。
     *
     * @param array<int, string[]> $rows
     * @return string[][]
     */
    public static function moving(array $rows, int $priceScale, int $rounding): array
    {
        try {
            Util::checkEnum($rounding, 4);
            Util::needItems($rows);
            $ps = $priceScale;
            if ($ps < 0 || $ps > 6) {
                throw Err::invalid(null, '平均単価の桁数が不正です', AllocateErrorCodes::PRICE_SCALE_OUT_OF_RANGE);
            }
            $rs = self::rows($rows, false);
            $Q = 0;
            $A = 0;
            $price = 0;
            $out = [];
            foreach ($rs as $row) {
                list($kind, $q, $a) = $row;
                $pay = 0;
                if ($kind === 'I') {
                    $Q = N::add($Q, $q);
                    $A = N::add($A, $a);
                    $price = self::price($A, $Q, $ps, $rounding);
                } else {
                    if (N::cmp($q, $Q) > 0) {
                        throw Err::invalid(null, '在庫より多い払出です', AllocateErrorCodes::ISSUE_MORE_THAN_STOCK);
                    }
                    $pay = self::pay($q, $Q, $A, $price, $ps, $rounding);
                    $Q = N::sub($Q, $q);
                    $A = N::sub($A, $pay);
                    if (N::sign($Q) === 0) {
                        $price = 0;
                    }
                }
                if (N::cmp($Q, Util::AMOUNT_LIMIT) >= 0 || N::cmp($A, Util::AMOUNT_LIMIT) >= 0
                    || N::cmp($price, Util::FIXED_LIMIT) >= 0) {
                    throw Err::range('在庫が範囲の外です', AllocateErrorCodes::STOCK_OUT_OF_RANGE);
                }
                $out[] = [Decimal::formatDecimal($Q, self::QTY_SCALE), N::toStr($A), Decimal::formatDecimal($price, $ps), N::toStr($pay)];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AVERAGE_MOVING, [$rows, $priceScale, $rounding]);
        }
    }

    /**
     * 総平均法。rows は ["I", 数量, 金額] の表（期首の繰越も I）。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）。
     *
     * @param array<int, string[]> $rows
     * @return string[]
     */
    public static function total(array $rows, string $issueQty, int $priceScale, int $rounding): array
    {
        try {
            Util::checkEnum($rounding, 4);
            Util::needItems($rows);
            list($iq, $isc) = Util::parseDec($issueQty);
            $ps = $priceScale;
            if ($ps < 0 || $ps > 6) {
                throw Err::invalid(null, '平均単価の桁数が不正です', AllocateErrorCodes::PRICE_SCALE_OUT_OF_RANGE);
            }
            $rs = self::rows($rows, true);
            if ($isc > self::QTY_SCALE || N::sign($iq) < 0) {
                throw Err::invalid(null, '払出数量が不正です', AllocateErrorCodes::ISSUE_QTY_INVALID);
            }
            $iq = N::mul($iq, N::pow10(self::QTY_SCALE - $isc));
            $Q = 0;
            $A = 0;
            foreach ($rs as $row) {
                $Q = N::add($Q, $row[1]);
                $A = N::add($A, $row[2]);
            }
            if (N::cmp($iq, $Q) > 0) {
                throw Err::invalid(null, '払出数量が在庫より多いです', AllocateErrorCodes::ISSUE_MORE_THAN_STOCK);
            }
            if (N::cmp($Q, Util::AMOUNT_LIMIT) >= 0 || N::cmp($A, Util::AMOUNT_LIMIT) >= 0) {
                throw Err::range('在庫が範囲の外です', AllocateErrorCodes::STOCK_OUT_OF_RANGE);
            }
            $price = self::price($A, $Q, $ps, $rounding);
            $pay = N::sign($iq) > 0 ? self::pay($iq, $Q, $A, $price, $ps, $rounding) : 0;
            return [Util::fmtDecChecked($price, $ps), N::toStr($pay), Decimal::formatDecimal(N::sub($Q, $iq), self::QTY_SCALE),
                N::toStr(N::sub($A, $pay))];
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_AVERAGE_TOTAL, [$rows, $issueQty, $priceScale, $rounding]);
        }
    }
}
