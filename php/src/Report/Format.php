<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Report;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Scaled;
use MileageTechno\HikariKit\Bizcore\Spec;
use MileageTechno\HikariKit\Bizcore\Utf8;
use MileageTechno\HikariKit\Report\ErrorCodes as ReportErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Report\ErrorCodes as LookCodes;

/**
 * 表示の整え（report.format.*。同じ値の繰り返しを空にする・表示の幅・幅に合わせる・金額の書き方）。
 *
 * 表示の幅は半角（ASCII の印字文字・半角カナ）が 1、それ以外が 2（制御文字は !INVALID）。文字は Utf8 のコードポイントで数える。
 * 手本は Python 版 hikarikit/report/report.py の Format。仕様は docs/report.md・docs/report-design.md。
 */
final class Format
{
    const BLANK_KNOWN = ['cols', 'mode', 'starts'];
    const FW_DIGIT = ['０', '１', '２', '３', '４', '５', '６', '７', '８', '９'];

    private function __construct()
    {
    }

    private static function needRange(int $v, int $lo, int $hi, ?string $errorCode = null): int
    {
        if ($v < $lo || $v > $hi) {
            throw Err::invalid(null, '範囲の外です', $errorCode ?? ComErrorCodes::BAD_ENUM);
        }
        return $v;
    }

    /**
     * 上の行と同じ値を空にする（mode 0 は左のキーから続けて同じ間だけ・1 は列ごと。starts の行は先頭として扱う）。
     *
     * @param array<int, array<int, string>> $table
     * @return array<int, array<int, string>>
     */
    public static function blankRepeats(array $table, string $spec): array
    {
        try {
            $rows = Scaled::needRows($table);
            $sp = Spec::parse($spec, self::BLANK_KNOWN);
            $cols = Util::cols($sp['cols'] ?? '', 'cols');
            $mode = Spec::int($sp, 'mode', 0, 1, 0);
            $st = Util::cols($sp['starts'] ?? '', 'starts');
            $w = Util::rect($rows);
            foreach ($cols as $c) {
                if ($c > $w) {
                    throw Err::invalid(null, '列番号が列数を超えています', ReportErrorCodes::COLUMN_OUT_OF_TABLE);
                }
            }
            $starts = [];
            foreach ($st as $s) {
                $starts[$s] = true;
            }
            $out = [];
            foreach ($rows as $i => $r) {
                $row = $r;
                if ($i > 0 && !isset($starts[$i + 1])) {
                    $prev = $rows[$i - 1];
                    $same = true;
                    foreach ($cols as $c) {
                        $eq = $r[$c - 1] === $prev[$c - 1];
                        if ($mode === 0) {
                            $same = $same && $eq;
                            if ($same) {
                                $row[$c - 1] = '';
                            }
                        } elseif ($eq) {
                            $row[$c - 1] = '';
                        }
                    }
                }
                $out[] = $row;
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_BLANK_REPEATS, [$table, $spec]);
        }
    }

    /** 表示の幅。 */
    public static function displayWidth(string $text): int
    {
        try {
            return Util::width($text);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_DISPLAY_WIDTH, [$text]);
        }
    }

    /**
     * 幅に合わせる（align 0 左・1 右・2 中央。overflow 0 は !RANGE・1 は切り詰め）。
     */
    public static function fit(string $text, int $width, int $align, int $overflow): string
    {
        $lookText = $text;
        try {
            $w = self::needRange($width, 0, 1000, ReportErrorCodes::BAD_WIDTH);
            $al = self::needRange($align, 0, 2);
            $ov = self::needRange($overflow, 0, 1);
            $tw = Util::width($text);
            if ($tw > $w) {
                if ($ov === 0) {
                    throw Err::range('幅に入りません', ReportErrorCodes::TEXT_TOO_WIDE);
                }
                $cut = '';
                $acc = 0;
                foreach (Utf8::cps($text) as $o) {
                    $cw = Util::cpWidth($o);
                    if ($acc + $cw > $w) {
                        break;
                    }
                    $cut .= Utf8::encode($o);
                    $acc += $cw;
                }
                $text = $cut;
                $tw = $acc;
            }
            $extra = $w - $tw;
            if ($al === 0) {
                return $text . str_repeat(' ', $extra);
            }
            if ($al === 1) {
                return str_repeat(' ', $extra) . $text;
            }
            $left = intdiv($extra, 2);
            return str_repeat(' ', $left) . $text . str_repeat(' ', $extra - $left);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_FIT, [$lookText, $width, $align, $overflow]);
        }
    }

    /**
     * 金額の書き方（桁区切り・全角・マイナスの書き方 0〜4・幅に右そろえ）。
     */
    public static function amount(string $value, int $width, int $negStyle, bool $comma, bool $fullwidth): string
    {
        try {
            [$m, $sc] = Scaled::parseDec($value);
            $w = self::needRange($width, 0, 1000, ReportErrorCodes::BAD_WIDTH);
            $ns = self::needRange($negStyle, 0, 4);
            $neg = $m < 0;
            $body = Scaled::fmtDec(abs($m), $sc);
            $dot = strpos($body, '.');
            if ($dot === false) {
                $ip = $body;
                $fp = '';
            } else {
                $ip = substr($body, 0, $dot);
                $fp = substr($body, $dot + 1);
            }
            if ($comma) {
                $g = [];
                while (strlen($ip) > 3) {
                    $g[] = substr($ip, -3);
                    $ip = substr($ip, 0, -3);
                }
                $g[] = $ip;
                $ip = implode(',', array_reverse($g));
            }
            $s = $ip . ($fp !== '' ? '.' . $fp : '');
            if ($fullwidth) {
                $res = '';
                $n = strlen($s);
                for ($i = 0; $i < $n; $i++) {
                    $ch = $s[$i];
                    if ($ch === ',') {
                        $res .= '，';
                    } elseif ($ch === '.') {
                        $res .= '．';
                    } else {
                        $res .= self::FW_DIGIT[(int) $ch];
                    }
                }
                $s = $res;
            }
            if ($neg) {
                if ($ns === 0) {
                    $s = ($fullwidth ? '－' : '-') . $s;
                } elseif ($ns === 1) {
                    $s = '▲' . $s;
                } elseif ($ns === 2) {
                    $s = '△' . $s;
                } elseif ($ns === 3) {
                    $s = $fullwidth ? '（' . $s . '）' : '(' . $s . ')';
                } else {
                    $s = $s . ($fullwidth ? '－' : '-');
                }
            }
            $tw = Util::width($s);
            if ($tw > $w && $w > 0) {
                throw Err::range('幅に入りません', ReportErrorCodes::TEXT_TOO_WIDE);
            }
            $pad = $fullwidth ? '　' : ' ';
            if ($w > 0) {
                $unit = $fullwidth ? 2 : 1;
                $k = intdiv($w - $tw, $unit);
                $s = str_repeat($pad, $k) . $s;
                if (($w - $tw) % $unit !== 0) {
                    $s = ' ' . $s;
                }
            }
            return $s;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_FORMAT_AMOUNT, [$value, $width, $negStyle, $comma, $fullwidth]);
        }
    }
}
