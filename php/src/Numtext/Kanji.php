<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Numtext;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\Numtext\ErrorCodes as NumtextErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Numtext\ErrorCodes as LookCodes;

/** 漢数字・大字。 */
final class Kanji
{
    const KD = ['〇' => 0, '一' => 1, '二' => 2, '三' => 3, '四' => 4, '五' => 5, '六' => 6, '七' => 7, '八' => 8, '九' => 9,
        '壱' => 1, '弐' => 2, '参' => 3];
    const KS = ['十' => 1, '拾' => 1, '百' => 2, '千' => 3];
    const KB = ['万' => 1, '億' => 2, '兆' => 3];
    const KANJI_MAX = 60;
    const KANJI_VALUE_LIMIT = 10000000000000000;   // 10^16

    private function __construct()
    {
    }

    /**
     * 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
     * 位取りの書き方（二〇二六）は 16 桁を超えると !RANGE。
     */
    public static function parse(string $text): int
    {
        try {
            $t = Utf8::chars($text);
            if (count($t) > self::KANJI_MAX) {
                throw Err::parse('文字列が長すぎます', null, NumtextErrorCodes::TEXT_TOO_LONG);
            }
            if (count($t) > 0 && $t[0] === '金') {
                array_shift($t);
            }
            $n = count($t);
            if ($n >= 2 && $t[$n - 2] === '円' && $t[$n - 1] === '也') {
                array_splice($t, $n - 2);
            } elseif ($n >= 1 && $t[$n - 1] === '円') {
                array_pop($t);
            }
            $n = count($t);
            if ($n === 0) {
                throw Err::parse('数字がありません', null, NumtextErrorCodes::NOT_A_NUMBER);
            }
            if ($n === 1 && $t[0] === '零') {
                return 0;
            }
            $all = true;
            foreach ($t as $c) {
                if (!isset(self::KD[$c])) {
                    $all = false;
                    break;
                }
            }
            if ($all) {   // 位取りの書き方（二〇二六）。一桁だけ（一）もここ
                if ($n > 16) {
                    throw Err::range('桁数が多すぎます', NumtextErrorCodes::TOO_MANY_DIGITS);
                }
                $v = 0;
                foreach ($t as $c) {
                    $v = $v * 10 + self::KD[$c];
                }
                return $v;
            }
            $pos = 0;
            $lastBig = 4;
            $total = 0;
            while (true) {
                $sec = 0;
                $lastSmall = 4;
                $anyTerm = false;
                while (true) {
                    $d = null;
                    if ($pos < $n && isset(self::KD[$t[$pos]]) && $t[$pos] !== '〇') {
                        $d = self::KD[$t[$pos]];
                        $pos++;
                    }
                    if ($pos < $n && isset(self::KS[$t[$pos]])) {
                        $o = self::KS[$t[$pos]];
                        if ($o >= $lastSmall) {
                            throw Err::parse('単位の順序が不正です', null, NumtextErrorCodes::BAD_UNIT_ORDER);
                        }
                        $sec += ($d === null ? 1 : $d) * Arith::POW10[$o];
                        $lastSmall = $o;
                        $pos++;
                        $anyTerm = true;
                        continue;
                    }
                    if ($d !== null) {
                        $sec += $d;
                        $anyTerm = true;
                    }
                    break;
                }
                if (!$anyTerm) {
                    throw Err::parse('数字がありません', null, NumtextErrorCodes::NOT_A_NUMBER);
                }
                if ($pos < $n && isset(self::KB[$t[$pos]])) {
                    $o = self::KB[$t[$pos]];
                    if ($o >= $lastBig) {
                        throw Err::parse('単位の順序が不正です', null, NumtextErrorCodes::BAD_UNIT_ORDER);
                    }
                    $total += $sec * Arith::POW10[4 * $o];
                    $lastBig = $o;
                    $pos++;
                    if ($pos === $n) {
                        break;
                    }
                    continue;
                }
                $total += $sec;
                if ($pos !== $n) {
                    throw Err::parse('読めない文字があります', null, NumtextErrorCodes::NOT_A_NUMBER);
                }
                break;
            }
            return $total;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_PARSE, [$text]);
        }
    }

    /** 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE。 */
    public static function toPositional(int $number): string
    {
        try {
            Arith::checkLongArg($number);
            if ($number < 0 || $number >= self::KANJI_VALUE_LIMIT) {
                throw Err::range('範囲の外です', NumtextErrorCodes::VALUE_OUT_OF_RANGE);
            }
            $digits = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
            $out = '';
            foreach (str_split((string) $number) as $c) {
                $out .= $digits[(int) $c];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_KANJI_TO_POSITIONAL, [$number]);
        }
    }
}
