<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Time;

use MileageTechno\HikariKit\Bizcore\Arith;
use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\Bizcore\Str;
use MileageTechno\HikariKit\Time\ErrorCodes as TimeErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Time\ErrorCodes as LookCodes;

/** 日時（`YYYY-MM-DD HH:MM`）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。関数 id time.datetime.*（Python の DateTime）。 */
final class DateTimeOps
{
    /** time.datetime.add_minutes の分の絶対値の上限（超えたら !RANGE） */
    const ADD_LIMIT = 10000000000;

    private function __construct()
    {
    }

    /** `YYYY-MM-DD HH:MM`（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID。 */
    private static function parseDt(string $s): int
    {
        $s = Core::cpFold($s);
        if (strlen($s) !== 16 || $s[10] !== ' ' || $s[13] !== ':' || !Util::digits(Str::sub($s, 11, 2)) || !Util::digits(Str::sub($s, 14))) {
            throw Err::invalid(null, 'YYYY-MM-DD HH:MM の形ではありません', TimeErrorCodes::DATETIME_FORMAT);
        }
        $n = Core::parseIso(Str::sub($s, 0, 10));
        $h = (int) Str::sub($s, 11, 2);
        $m = (int) Str::sub($s, 14);
        if ($h > 23 || $m > 59) {
            throw Err::invalid(null, '時刻が不正です', TimeErrorCodes::BAD_DATETIME_TIME);
        }
        return $n * 1440 + $h * 60 + $m;
    }

    /** 日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE。 */
    public static function addMinutes(string $datetimeText, int $minutes): string
    {
        try {
            $t = self::parseDt($datetimeText);
            if (abs($minutes) > self::ADD_LIMIT) {
                throw Err::range('分が大きすぎます', TimeErrorCodes::ADD_MINUTES_TOO_LARGE);
            }
            $t += $minutes;
            $n = Arith::fdiv($t, 1440);
            $hm = Arith::fmod($t, 1440);
            if ($n < Core::MIN_ORD || $n > Core::MAX_ORD) {
                throw Err::range('日時が範囲の外です', TimeErrorCodes::DATETIME_OUT_OF_RANGE);
            }
            return sprintf('%s %02d:%02d', Core::fmtDate($n), intdiv($hm, 60), $hm % 60);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DATETIME_ADD_MINUTES, [$datetimeText, $minutes]);
        }
    }

    /** 2 つの日時の間の分（終了 − 開始。終了が前なら負）。 */
    public static function diffMinutes(string $fromDatetime, string $toDatetime): int
    {
        try {
            $a = self::parseDt($fromDatetime);
            $b = self::parseDt($toDatetime);
            return $b - $a;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_DATETIME_DIFF_MINUTES, [$fromDatetime, $toDatetime]);
        }
    }
}
