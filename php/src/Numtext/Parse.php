<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Bizcore\ErrorCodes as BizcoreErrorCodes;
use MileageTechno\HikariKit\Numtext\ErrorCodes as NumtextErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Numtext\ErrorCodes as LookCodes;

/** 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする。 */
final class Parse
{
    const SMALL = ['千' => 3, '百' => 2, '十' => 1];
    const BIG = ['兆' => 3, '億' => 2, '万' => 1];
    const K = 1000000;   // 10^RUN_FRAC_AMOUNT

    private function __construct()
    {
    }

    /**
     * 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
     * 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE。例: `¥1,234.567`・scale 2・四捨五入 → 123457。
     */
    public static function fixed(string $text, int $scale, int $rounding): int
    {
        try {
            Util::checkMode($rounding);
            if ($scale < 0 || $scale > 9) {
                throw Err::invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes::BAD_DIGITS);
            }
            list($body, $neg) = Util::stripWrappers($text);
            if (preg_match(Util::NUM_FULL_RE, $body, $m) !== 1) {
                throw Err::parse('数字として読めません', null, NumtextErrorCodes::NOT_A_NUMBER);
            }
            $flag = false;
            list($u, $f) = Util::numValue($m[0], Util::RUN_FRAC_FIXED, $flag);
            if ($flag) {
                throw Err::range('桁数が多すぎます', NumtextErrorCodes::TOO_MANY_DIGITS);
            }
            $v = N::roundDiv(N::mul($u, N::pow10($scale)), N::pow10($f), $rounding);
            if (N::cmp($v, Util::FIXED_LIMIT) >= 0) {
                throw Err::range('範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            return (int) ($neg ? N::neg($v) : $v);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PARSE_FIXED, [$text, $scale, $rounding]);
        }
    }

    /**
     * 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
     * 読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
     */
    public static function amount(string $text, int $rounding): int
    {
        try {
            Util::checkMode($rounding);
            list($body, $neg) = Util::stripWrappers($text);
            if ($body === '') {
                throw Err::parse('数字がありません', null, NumtextErrorCodes::NOT_A_NUMBER);
            }
            $flag = false;
            $pos = 0;
            $n = strlen($body);
            $lastBig = 4;
            $total = 0;
            while (true) {
                $sec = 0;
                $lastSmall = 4;
                $anyTerm = false;
                while (true) {
                    // 数字の並び（あれば）
                    $num = null;
                    if (preg_match(Util::NUM_RE, $body, $m, 0, $pos) === 1) {
                        list($u, $f) = Util::numValue($m[0], Util::RUN_FRAC_AMOUNT, $flag);
                        $num = N::mul($u, N::pow10(Util::RUN_FRAC_AMOUNT - $f));
                        $pos += strlen($m[0]);
                    }
                    $ch = $pos < $n ? Str::sub($body, $pos, 3) : '';
                    if ($ch !== '' && isset(self::SMALL[$ch])) {
                        $o = self::SMALL[$ch];
                        if ($o >= $lastSmall) {
                            throw Err::parse('単位の順序が不正です', null, NumtextErrorCodes::BAD_UNIT_ORDER);
                        }
                        $sec = N::add($sec, N::mul($num === null ? self::K : $num, N::pow10($o)));
                        $lastSmall = $o;
                        $pos += 3;
                        $anyTerm = true;
                        continue;
                    }
                    if ($num !== null) {
                        $sec = N::add($sec, $num);
                        $anyTerm = true;
                    }
                    break;
                }
                if (!$anyTerm) {
                    throw Err::parse('数字がありません', null, NumtextErrorCodes::NOT_A_NUMBER);
                }
                $ch = $pos < $n ? Str::sub($body, $pos, 3) : '';
                if ($ch !== '' && isset(self::BIG[$ch])) {
                    $o = self::BIG[$ch];
                    if ($o >= $lastBig) {
                        throw Err::parse('単位の順序が不正です', null, NumtextErrorCodes::BAD_UNIT_ORDER);
                    }
                    $total = N::add($total, N::mul($sec, N::pow10(4 * $o)));
                    $lastBig = $o;
                    $pos += 3;
                    if ($pos === $n) {
                        break;
                    }
                    continue;
                }
                $total = N::add($total, $sec);
                if ($pos !== $n) {
                    throw Err::parse('読めない文字があります', null, NumtextErrorCodes::NOT_A_NUMBER);
                }
                break;
            }
            if ($flag) {
                throw Err::range('桁数が多すぎます', NumtextErrorCodes::TOO_MANY_DIGITS);
            }
            $v = N::roundDiv($total, self::K, $rounding);
            if (N::cmp($v, Util::AMOUNT_LIMIT) >= 0) {
                throw Err::range('範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            return (int) ($neg ? N::neg($v) : $v);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PARSE_AMOUNT, [$text, $rounding]);
        }
    }
}
