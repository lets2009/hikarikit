<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Allocate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Money\Rounding;
use MileageTechno\HikariKit\Money\Tax;
use MileageTechno\HikariKit\Allocate\ErrorCodes as AllocateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Allocate\ErrorCodes as LookCodes;

/** 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）。 */
final class Split
{
    const REMAINDER_MODES = 4;     // 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整

    private function __construct()
    {
    }

    /**
     * 余りの大きい順（同点は前の行）に並べた添字
     *
     * @param int[] $idx
     * @param array<int, int|\MileageTechno\HikariKit\Bizcore\Big> $rems
     * @return int[]
     */
    private static function orderByRemainder(array $idx, array $rems): array
    {
        usort($idx, function ($a, $b) use ($rems) {
            $c = N::cmp($rems[$b], $rems[$a]);   // 余りの大きい順
            return $c !== 0 ? $c : $a <=> $b;
        });
        return $idx;
    }

    /**
     * total（0 以上）を重み w（0 以上・合計は正）で配る。
     *
     * @param int $total
     * @param int[] $w
     * @return int[]
     */
    private static function splitAbs(int $total, array $w, int $mode): array
    {
        $s = N::sum($w);
        $n = count($w);
        $pos = [];
        for ($i = 0; $i < $n; $i++) {
            if ($w[$i] > 0) {
                $pos[] = $i;
            }
        }
        $last = $pos[count($pos) - 1];
        if ($mode === 3) {
            $shares = [];
            foreach ($w as $x) {
                $shares[] = N::roundDiv(N::mul($total, $x), $s, 1);
            }
            $shares[$last] = N::add($shares[$last], N::sub($total, N::sum($shares)));
            if (N::sign($shares[$last]) < 0) {
                throw Err::range('調整した値が負になります', AllocateErrorCodes::ADJUSTED_NEGATIVE);
            }
            return $shares;
        }
        $shares = [];
        $rems = [];
        foreach ($w as $i => $x) {
            list($q, $r) = N::divmod(N::mul($total, $x), $s);
            $shares[] = $q;
            $rems[$i] = $r;
        }
        $rem = (int) N::sub($total, N::sum($shares));
        if ($mode === 0) {
            $order = self::orderByRemainder($pos, $rems);
            for ($k = 0; $k < $rem && $k < count($order); $k++) {
                $shares[$order[$k]] = N::add($shares[$order[$k]], 1);
            }
        } elseif ($mode === 1) {
            $shares[$pos[0]] = N::add($shares[$pos[0]], $rem);
        } else {
            $shares[$last] = N::add($shares[$last], $rem);
        }
        return $shares;
    }

    /**
     * @param int[] $weights
     * @return int[]
     */
    private static function byRatioImpl(int $total, array $weights, int $mode): array
    {
        Util::checkEnum($mode, self::REMAINDER_MODES);
        $bad = count($weights) === 0;
        foreach ($weights as $x) {
            if ($x < 0) {
                $bad = true;
            }
        }
        if ($bad || N::sign(N::sum($weights)) === 0) {
            throw Err::invalid(null, '重みが不正です', AllocateErrorCodes::WEIGHTS_INVALID);
        }
        Util::amountOk($total);
        if (N::cmp(N::sum($weights), Util::AMOUNT_LIMIT) >= 0) {
            throw Err::range('重みの合計が範囲の外です', AllocateErrorCodes::SUM_OUT_OF_RANGE);
        }
        $sh = self::splitAbs($total < 0 ? -$total : $total, $weights, $mode);
        $out = [];
        foreach ($sh as $x) {
            $out[] = (int) ($total < 0 ? N::neg($x) : $x);
        }
        return $out;
    }

    /**
     * total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
     * 重みが空・負・合計 0 は !INVALID。|total| ≥ 10^15・重みの合計 ≥ 10^15・要素 1000 超は !RANGE（3 は調整が負になっても !RANGE）。
     *
     * @param int[] $weights
     * @return int[]
     */
    public static function byRatio(int $total, array $weights, int $remainder): array
    {
        try {
            Util::checkEnum($remainder, self::REMAINDER_MODES);
            Util::checkLongs([$total]);
            Util::checkLongs($weights);
            Util::needItems($weights);
            return self::byRatioImpl($total, $weights, $remainder);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SPLIT_BY_RATIO, [$total, $weights, $remainder]);
        }
    }

    /**
     * total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
     * n < 1 は !INVALID、n > 1000・|total| ≥ 10^15 は !RANGE。負の total は符号を戻す。
     *
     * @return int[]
     */
    public static function equal(int $total, int $n, int $remainder): array
    {
        try {
            Util::checkEnum($remainder, 4);
            Util::checkLongs([$total]);
            if ($n < 1) {
                throw Err::invalid(null, '人数が 1 未満です', AllocateErrorCodes::PEOPLE_LESS_THAN_1);
            }
            Util::amountOk($total);
            if ($n > 1000) {
                throw Err::range('人数が多すぎます', AllocateErrorCodes::PEOPLE_TOO_MANY);
            }
            $a = $total < 0 ? -$total : $total;
            $q = intdiv($a, $n);
            $r = $a % $n;
            $out = array_fill(0, $n, $q);
            if ($remainder === 0) {
                for ($i = 0; $i < $r; $i++) {
                    $out[$i]++;
                }
            } elseif ($remainder === 1) {
                for ($i = 0; $i < $r; $i++) {
                    $out[$n - 1 - $i]++;
                }
            } elseif ($remainder === 2) {
                $out[0] += $r;
            } else {
                $out[$n - 1] += $r;
            }
            if ($total < 0) {
                foreach ($out as $i => $x) {
                    $out[$i] = -$x;
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SPLIT_EQUAL, [$total, $n, $remainder]);
        }
    }

    /**
     * 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
     * amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。範囲の上限（10^15 など）は見ない。
     *
     * @param int[] $amounts
     * @return int[]
     */
    public static function discountShares(array $amounts, int $discount, int $remainder): array
    {
        Util::checkEnum($remainder, self::REMAINDER_MODES);
        Util::checkLongs($amounts);
        Util::checkLongs([$discount]);
        $bad = count($amounts) === 0 || $discount < 0 || N::cmp($discount, N::sum($amounts)) > 0;
        foreach ($amounts as $x) {
            if ($x < 0) {
                $bad = true;
            }
        }
        if ($bad) {
            throw Err::invalid(null, '明細・値引きが不正です', AllocateErrorCodes::LINES_DISCOUNT_INVALID);
        }
        return self::discountSharesImpl(array_values($amounts), $discount, $remainder);
    }

    /**
     * 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す（discountShares を引いた残り）。
     * 明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID。値引き 0 はそのまま返す。
     * 値引き ≥ 10^15・明細の合計 ≥ 10^15・明細 1000 超は !RANGE。
     *
     * @param int[] $amounts
     * @return int[]
     */
    public static function discount(array $amounts, int $discount, int $remainder): array
    {
        try {
            Util::checkEnum($remainder, self::REMAINDER_MODES);
            Util::checkLongs($amounts);
            Util::checkLongs([$discount]);
            Util::needItems($amounts);
            $bad = count($amounts) === 0 || $discount < 0 || N::cmp($discount, N::sum($amounts)) > 0;
            foreach ($amounts as $x) {
                if ($x < 0) {
                    $bad = true;
                }
            }
            if ($bad) {
                throw Err::invalid(null, '明細・値引きが不正です', AllocateErrorCodes::LINES_DISCOUNT_INVALID);
            }
            if ($discount === 0) {
                return array_values($amounts);
            }
            Util::amountOk($discount);
            if (N::cmp(N::sum($amounts), Util::AMOUNT_LIMIT) >= 0) {
                throw Err::range('明細の合計が範囲の外です', AllocateErrorCodes::SUM_OUT_OF_RANGE);
            }
            $sh = self::discountSharesImpl(array_values($amounts), $discount, $remainder);
            $out = [];
            foreach ($amounts as $i => $a) {
                $out[] = $a - $sh[$i];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SPLIT_DISCOUNT, [$amounts, $discount, $remainder]);
        }
    }

    /**
     * 税抜の合計に 1 回だけ消費税を計算し（money の Tax::taxOfNet）、その税を明細の税抜金額の比で配る。
     * 行は [税抜, 消費税, 税込]（文字列）。税率 0〜100 以外・明細が空・負の金額は !INVALID、合計 ≥ 10^15 は !RANGE。合計 0 なら全行 0。
     *
     * @param int[] $nets
     * @return string[][]
     */
    public static function taxToLines(array $nets, int $rate, int $rounding, int $remainder): array
    {
        try {
            Util::checkEnum($rounding, 4);
            Util::checkEnum($remainder, self::REMAINDER_MODES);
            Util::checkLongs($nets);
            Util::needItems($nets);
            $bad = count($nets) === 0 || $rate < 0 || $rate > 100;
            foreach ($nets as $x) {
                if ($x < 0) {
                    $bad = true;
                }
            }
            if ($bad) {
                throw Err::invalid(null, '明細・税率が不正です', AllocateErrorCodes::LINES_TAX_INVALID);
            }
            $total = N::sum($nets);
            Util::amountOk($total);
            $tax = Tax::taxOfNet((int) $total, $rate, Rounding::ofCode($rounding));
            $sh = N::sign($total) > 0 ? self::byRatioImpl($tax, $nets, $remainder) : array_fill(0, count($nets), 0);
            $out = [];
            foreach ($nets as $i => $n) {
                $out[] = [(string) $n, (string) $sh[$i], (string) ($n + $sh[$i])];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_SPLIT_TAX_TO_LINES, [$nets, $rate, $rounding, $remainder]);
        }
    }

    /**
     * @param int[] $amounts
     * @return int[]
     */
    private static function discountSharesImpl(array $amounts, int $disc, int $mode): array
    {
        $n = count($amounts);
        $total = N::sum($amounts);
        if ($disc === 0 || N::sign($total) === 0) {
            return array_fill(0, $n, 0);
        }
        if ($mode === 3) {
            $sh = [];
            foreach ($amounts as $a) {
                $sh[] = N::roundDiv(N::mul($disc, $a), $total, 1);
            }
            $carry = N::sub($disc, N::sum($sh));
            for ($i = $n - 1; $i >= 0; $i--) {          // 合計との差を最後の行から。入りきらない分は前の行へ順に回す
                $v = N::add($sh[$i], $carry);
                $sh[$i] = N::min(N::max($v, 0), $amounts[$i]);
                $carry = N::sub($v, $sh[$i]);
            }
            return array_map('intval', $sh);
        }
        $sh = [];
        $rems = [];
        foreach ($amounts as $i => $a) {
            list($q, $r) = N::divmod(N::mul($disc, $a), $total);
            $sh[] = $q;
            $rems[$i] = $r;
        }
        $rem = N::sub($disc, N::sum($sh));
        if ($mode === 0) {
            $idx = [];
            for ($i = 0; $i < $n; $i++) {
                if ($amounts[$i] > 0) {
                    $idx[] = $i;
                }
            }
            $order = self::orderByRemainder($idx, $rems);
            $r = (int) $rem;
            for ($k = 0; $k < $r && $k < count($order); $k++) {
                $sh[$order[$k]] = N::add($sh[$order[$k]], 1);
            }
        } else {
            $range = $mode === 1 ? range(0, $n - 1) : range($n - 1, 0, -1);
            foreach ($range as $i) {
                $take = N::min($rem, N::sub($amounts[$i], $sh[$i]));
                $sh[$i] = N::add($sh[$i], $take);
                $rem = N::sub($rem, $take);
            }
        }
        return array_map('intval', $sh);
    }
}
