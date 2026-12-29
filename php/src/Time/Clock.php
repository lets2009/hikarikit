<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Time;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Time\ErrorCodes as TimeErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Time\ErrorCodes as LookCodes;

/** 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。時刻の読み書きと計算（関数 id time.clock.*）。 */
final class Clock
{
    /** 時刻の上限（47:59 を 0:00 からの分で） */
    const CLOCK_MAX = 2879;
    /** time.clock.add_minutes の分の絶対値の上限（超えたら !RANGE） */
    const ADD_LIMIT = 10000000;

    private function __construct()
    {
    }

    /** `HH:MM`（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE。 */
    public static function clockMinutes(string $text): int
    {
        if (strlen($text) !== 5 || $text[2] !== ':' || !Util::digits(Str::sub($text, 0, 2)) || !Util::digits(Str::sub($text, 3))) {
            throw Err::invalid(null, 'HH:MM の形ではありません', TimeErrorCodes::CLOCK_FORMAT);
        }
        $h = (int) Str::sub($text, 0, 2);
        $m = (int) Str::sub($text, 3);
        if ($m > 59) {
            throw Err::invalid(null, '分は 00〜59 です', TimeErrorCodes::MINUTE_OVER_59);
        }
        if ($h > 47) {
            throw Err::range('時は 00〜47 です', TimeErrorCodes::CLOCK_HOUR_OUT_OF_RANGE);
        }
        return $h * 60 + $m;
    }

    public static function formatClock(int $t): string
    {
        return sprintf('%02d:%02d', intdiv($t, 60), $t % 60);
    }

    /**
     * 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を `HH:MM` にする。
     * 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
     */
    public static function parse(string $text): string
    {
        try {
            $s = Util::readText($text);
            $ampm = null;
            if (Util::startsWith($s, '午前')) {
                $ampm = 0;
                $s = Str::sub($s, 6);
            } elseif (Util::startsWith($s, '午後')) {
                $ampm = 1;
                $s = Str::sub($s, 6);
            }
            if (strpos($s, ':') !== false) {
                list($h, , $mm) = Util::partition($s, ':');
                if (!(strlen($h) >= 1 && strlen($h) <= 2 && Util::digits($h) && strlen($mm) === 2 && Util::digits($mm))) {
                    throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
                }
                $hh = (int) $h;
                $m = (int) $mm;
            } elseif (strpos($s, '時') !== false) {
                list($h, , $rest) = Util::partition($s, '時');
                if (!(strlen($h) >= 1 && strlen($h) <= 2 && Util::digits($h))) {
                    throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
                }
                $hh = (int) $h;
                if ($rest === '') {
                    $m = 0;
                } elseif ($rest === '半') {
                    $m = 30;
                } elseif (Util::endsWith($rest, '分') && strlen($rest) - 3 >= 1 && strlen($rest) - 3 <= 2
                    && Util::digits(Str::sub($rest, 0, strlen($rest) - 3))) {
                    $m = (int) Str::sub($rest, 0, strlen($rest) - 3);
                } else {
                    throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
                }
            } elseif (strlen($s) === 4 && Util::digits($s) && $ampm === null) {
                $hh = (int) Str::sub($s, 0, 2);
                $m = (int) Str::sub($s, 2);
            } else {
                throw Err::parse('読み取れません', null, TimeErrorCodes::UNREADABLE);
            }
            if ($m > 59) {
                throw Err::invalid(null, '分は 00〜59 です', TimeErrorCodes::MINUTE_OVER_59);
            }
            if ($ampm !== null) {
                if ($hh > 11) {
                    throw Err::invalid(null, '午前・午後は 0〜11 時です', TimeErrorCodes::BAD_AMPM_HOUR);
                }
                $hh += 12 * $ampm;
            } elseif ($hh > 47) {
                throw Err::range('時は 00〜47 です', TimeErrorCodes::CLOCK_HOUR_OUT_OF_RANGE);
            }
            return self::formatClock($hh * 60 + $m);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_PARSE, [$text]);
        }
    }

    /** 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。 */
    public static function format(string $time, int $style): string
    {
        try {
            if ($style < 0 || $style > 4) {
                throw Err::invalid(null, '書き方の番号が不正です', ComErrorCodes::BAD_ENUM);
            }
            $t = self::clockMinutes($time);
            $h = intdiv($t, 60);
            $m = $t % 60;
            if ($style === 0) {
                return sprintf('%02d:%02d', $h, $m);
            }
            if ($style === 1) {
                return sprintf('%d:%02d', $h, $m);
            }
            if ($style === 2) {
                return $h . '時' . $m . '分';
            }
            if ($style === 3) {
                if ($m === 0) {
                    return $h . '時';
                }
                if ($m === 30) {
                    return $h . '時半';
                }
                return $h . '時' . $m . '分';
            }
            if ($h >= 24) {
                throw Err::range('午前・午後は 24 時未満だけです', TimeErrorCodes::AMPM_NOT_ALLOWED);
            }
            return ($h < 12 ? '午前' : '午後') . ($h % 12) . '時' . $m . '分';
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_FORMAT, [$time, $style]);
        }
    }

    /** 時刻を 0:00 からの分にする（00:00〜47:59）。 */
    public static function toMinutes(string $time): int
    {
        try {
            return self::clockMinutes($time);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_TO_MINUTES, [$time]);
        }
    }

    /** 0:00 からの分（0〜2879）を時刻にする。外は !RANGE。 */
    public static function fromMinutes(int $minutes): string
    {
        try {
            if ($minutes < 0 || $minutes > self::CLOCK_MAX) {
                throw Err::range('分は 0〜2879 です', TimeErrorCodes::CLOCK_RESULT_OUT_OF_RANGE);
            }
            return self::formatClock($minutes);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_FROM_MINUTES, [$minutes]);
        }
    }

    /** 2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす。 */
    public static function diffMinutes(string $fromTime, string $toTime, bool $overnight): int
    {
        try {
            $x = self::clockMinutes($fromTime);
            $y = self::clockMinutes($toTime);
            if ($y < $x) {
                if (!$overnight) {
                    throw Err::invalid(null, '終了が開始より前です', TimeErrorCodes::TIME_PERIOD_REVERSED);
                }
                return $y + 1440 - $x;
            }
            return $y - $x;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_DIFF_MINUTES, [$fromTime, $toTime, $overnight]);
        }
    }

    /** 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE。 */
    public static function addMinutes(string $time, int $minutes): string
    {
        try {
            $t = self::clockMinutes($time);
            if (abs($minutes) > self::ADD_LIMIT) {
                throw Err::range('分が大きすぎます', TimeErrorCodes::ADD_MINUTES_TOO_LARGE);
            }
            $r = $t + $minutes;
            if ($r < 0 || $r > self::CLOCK_MAX) {
                throw Err::range('結果が 00:00〜47:59 の外です', TimeErrorCodes::CLOCK_RESULT_OUT_OF_RANGE);
            }
            return self::formatClock($r);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_ADD_MINUTES, [$time, $minutes]);
        }
    }

    /** 2 つの時間帯の重なる分。開始が終了より後なら !INVALID。 */
    public static function overlapMinutes(string $aFrom, string $aTo, string $bFrom, string $bTo): int
    {
        try {
            $x1 = self::clockMinutes($aFrom);
            $x2 = self::clockMinutes($aTo);
            $y1 = self::clockMinutes($bFrom);
            $y2 = self::clockMinutes($bTo);
            if ($x1 > $x2 || $y1 > $y2) {
                throw Err::invalid(null, '開始が終了より後です', TimeErrorCodes::TIME_PERIOD_REVERSED);
            }
            return max(0, min($x2, $y2) - max($x1, $y1));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_CLOCK_OVERLAP_MINUTES, [$aFrom, $aTo, $bFrom, $bTo]);
        }
    }
}
