<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;

/**
 * 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
 * Python 版 bizcore.scaled の移植。
 *
 * 小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
 * 途中の計算は 64 ビットを超えてよい（Big を使う）。**答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す**。
 * 答えと範囲だけを ck で確かめる。
 */
final class Scaled
{
    /** 一覧の長さ・表の行数の上限 */
    const N_MAX = 100000;
    /** 小数 1 つの数字の個数の上限 */
    const DIG_TOTAL = 15;
    /** 小数点以下の桁数の上限 */
    const DIG_FRAC = 9;
    /** 共通の桁数にそろえた値の絶対値の上限（これ未満） */
    const SCALED_MAX = 1000000000000000;

    private function __construct()
    {
    }

    /**
     * 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（途中の値には使わない）。int を返す。
     *
     * @param int|Big $x
     */
    public static function ck($x): int
    {
        return Arith::checkI64($x);
    }

    /**
     * 小数の文字列 → [整数, 小数点以下の桁数]。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE。
     *
     * @return array{0: int, 1: int}
     */
    public static function parseDec(string $s): array
    {
        if (preg_match('/\A(-?)([0-9]+)(?:\.([0-9]+))?\z/', $s, $m) !== 1) {
            throw Err::invalid(null, '小数ではありません', BizcoreErrorCodes::NOT_DECIMAL);
        }
        $ip = $m[2];
        $fp = isset($m[3]) ? $m[3] : '';
        if (strlen($ip) + strlen($fp) > self::DIG_TOTAL || strlen($fp) > self::DIG_FRAC) {
            throw Err::range('小数の桁が多すぎます', BizcoreErrorCodes::DECIMAL_TOO_LONG);
        }
        $v = (int) ltrim($ip . $fp, '0');
        return [$m[1] === '-' ? -$v : $v, strlen($fp)];
    }

    /**
     * spec の小数 → [整数, 桁数]。形・桁数の誤りは !INVALID@名前。
     *
     * @param array<string, string> $spec
     * @return array{0: int, 1: int}
     */
    public static function sDec(array $spec, string $name): array
    {
        try {
            return self::parseDec($spec[$name]);
        } catch (HikariKitError $e) {
            throw Err::invalid($name, '小数の指定が不正です', BizcoreErrorCodes::BAD_DECIMAL_SPEC);
        }
    }

    /** 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE。 */
    public static function rescale(int $m, int $sc, int $S): int
    {
        $k = $S - $sc;
        if ($m === 0) {
            return 0;
        }
        $x = Big::ofInt($m)->mulPow10($k);
        if (Big::cmp($x->abs(), self::SCALED_MAX) >= 0) {
            throw Err::range('値が大きすぎます', BizcoreErrorCodes::VALUE_TOO_LARGE);
        }
        return (int) $x->toInt();
    }

    /**
     * 小数の文字列の一覧 → [共通の桁数にそろえた整数の配列, S]。空の一覧は [[], 0]。件数が nmax を超えれば !RANGE。
     *
     * @param string[] $items
     * @return array{0: int[], 1: int}
     */
    public static function parseDlist(array $items, int $nmax = self::N_MAX): array
    {
        if (count($items) === 0) {
            return [[], 0];
        }
        // 値と桁数は別々の整数の配列で持つ（1 件ごとに小さな配列を作るとメモリを食う）
        $vs = [];
        $cs = [];
        $S = 0;
        foreach ($items as $p) {
            $d = self::parseDec($p);
            $vs[] = $d[0];
            $cs[] = $d[1];
            if ($d[1] > $S) {
                $S = $d[1];
            }
        }
        if (count($vs) > $nmax) {
            throw Err::range('件数が多すぎます', BizcoreErrorCodes::TOO_MANY_ITEMS);
        }
        $out = [];
        foreach ($vs as $i => $v) {
            $out[] = self::rescale($v, $cs[$i], $S);
        }
        return [$out, $S];
    }

    /**
     * 桁数 S の整数の配列を桁数 S2（>= S）にそろえる。
     *
     * @param int[] $xs
     * @return int[]
     */
    public static function realign(array $xs, int $S, int $S2): array
    {
        $out = [];
        foreach ($xs as $x) {
            $out[] = self::rescale($x, $S, $S2);
        }
        return $out;
    }

    /**
     * 文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）。
     *
     * @param array<int, mixed> $items
     * @return array<int, mixed>
     */
    public static function needList(array $items, int $nmax = self::N_MAX): array
    {
        if (count($items) > $nmax) {
            throw Err::range('件数が多すぎます', BizcoreErrorCodes::TOO_MANY_ITEMS);
        }
        return $items;
    }

    /**
     * 表の行数を確かめる（nmax を超えたら !RANGE）。
     *
     * @param array<int, mixed> $rows
     * @return array<int, mixed>
     */
    public static function needRows(array $rows, int $nmax = self::N_MAX): array
    {
        if (count($rows) > $nmax) {
            throw Err::range('行が多すぎます', BizcoreErrorCodes::TOO_MANY_ROWS);
        }
        return $rows;
    }

    /**
     * (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）
     *
     * @param int|Big $m
     */
    public static function fmtDec($m, int $sc): string
    {
        return Decimal::formatDecimal($m, $sc);
    }

    /**
     * 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE。
     *
     * @param int|Big $m
     */
    public static function fmtAns($m, int $sc): string
    {
        return self::fmtDec(self::ck($m), $sc);
    }

    /** 端数処理の番号 0〜3（外は !INVALID） */
    public static function pMode(int $mode): int
    {
        return Arith::checkRoundMode($mode);
    }

    /** 小数点以下の桁数 0〜9（外は !INVALID） */
    public static function pDigits(int $d): int
    {
        if ($d < 0 || $d > self::DIG_FRAC) {
            throw Err::invalid(null, '桁数が 0〜9 ではありません', BizcoreErrorCodes::BAD_DIGITS);
        }
        return $d;
    }

    /** lo〜hi の整数（外は !INVALID） */
    public static function pRange(int $v, int $lo, int $hi): int
    {
        if ($v < $lo || $v > $hi) {
            throw Err::invalid(null, '範囲の外です', BizcoreErrorCodes::INTEGER_NOT_ALLOWED);
        }
        return $v;
    }

    /**
     * num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし。上限と比べるだけの値に使う）。int か Big。
     *
     * @param int|Big $num
     * @param int|Big $den
     * @return int|Big
     */
    public static function divRoundNock($num, $den, int $e, int $mode)
    {
        if ($e >= 0) {
            return Arith::roundDivBig(Big::of($num)->mulPow10($e), $den, $mode);
        }
        return Arith::roundDivBig($num, Big::of($den)->mulPow10(-$e), $mode);
    }

    /**
     * num ÷ den × 10^e を端数処理した整数。途中は 64 ビットを超えてよい。答えが 64 ビットに入らなければ !RANGE。
     *
     * @param int|Big $num
     * @param int|Big $den
     */
    public static function divRound($num, $den, int $e, int $mode): int
    {
        return self::ck(self::divRoundNock($num, $den, $e, $mode));
    }

    /**
     * 値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。
     *
     * @param int|Big $num
     * @param int|Big $den
     */
    public static function scaledDiv($num, $den, int $sFrom, int $d, int $mode): int
    {
        return self::divRound($num, $den, $d - $sFrom, $mode);
    }

    /**
     * sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。浮動小数点を使わず、整数の平方根で正確に。
     * r = isqrt(⌊W×10^2e ÷ D⌋)。四捨五入・銀行型の半分の判定は 4×W×10^2e と D×(2r+1)^2 の比べ。答えが 64 ビットに入らなければ !RANGE。
     *
     * @param int|Big $W
     * @param int|Big $D
     */
    public static function sqrtRatioRound($W, $D, int $e, int $mode): int
    {
        $X = Big::of($W)->mulPow10(2 * $e);
        $Db = Big::of($D);
        $r = $X->fdiv($Db)->isqrt();
        if ($mode === 0) {
            return self::ck($r);
        }
        $exact = Big::cmp($r->mul($r)->mul($Db), $X) === 0;
        if ($mode === 2) {
            return self::ck($r->add($exact ? 0 : 1));
        }
        $lhs = $X->mul(4);
        $rhs = $Db->mul($r->mul(2)->add(1)->pow(2));
        $c = Big::cmp($lhs, $rhs);
        if ($mode === 1) {
            $up = $c >= 0;
        } else {
            $up = $c > 0 || ($c === 0 && !$r->isEven());
        }
        return self::ck($r->add($up ? 1 : 0));
    }

    /** 10^k（k は 0〜18。外は !RANGE） */
    public static function pow10(int $k): int
    {
        return Arith::pow10($k);
    }
}
