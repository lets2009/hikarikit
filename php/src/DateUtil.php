<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeImmutable;
use DateTimeInterface;
use DateTimeZone;

/**
 * 内部用。日付は「1970-01-01 からの日数」（通し番号）で計算する。
 * タイムゾーンや夏時間の影響を受けない。
 */
final class DateUtil
{
    private function __construct()
    {
    }

    public static function isLeapYear(int $y): bool
    {
        return ($y % 4 === 0 && $y % 100 !== 0) || $y % 400 === 0;
    }

    public static function daysInMonth(int $y, int $m): int
    {
        switch ($m) {
            case 2:
                return self::isLeapYear($y) ? 29 : 28;
            case 4:
            case 6:
            case 9:
            case 11:
                return 30;
            default:
                return 31;
        }
    }

    /** 年月日 → 通し番号（1970-01-01 = 0） */
    public static function serial(int $y, int $m, int $d): int
    {
        $y -= $m <= 2 ? 1 : 0;
        $era = intdiv($y >= 0 ? $y : $y - 399, 400);
        $yoe = $y - $era * 400;
        $doy = intdiv(153 * ($m + ($m > 2 ? -3 : 9)) + 2, 5) + $d - 1;
        $doe = $yoe * 365 + intdiv($yoe, 4) - intdiv($yoe, 100) + $doy;
        return $era * 146097 + $doe - 719468;
    }

    /** 通し番号 → [年, 月, 日] */
    public static function ymd(int $z): array
    {
        $z += 719468;
        $era = intdiv($z >= 0 ? $z : $z - 146096, 146097);
        $doe = $z - $era * 146097;
        $yoe = intdiv($doe - intdiv($doe, 1460) + intdiv($doe, 36524) - intdiv($doe, 146096), 365);
        $y = $yoe + $era * 400;
        $doy = $doe - (365 * $yoe + intdiv($yoe, 4) - intdiv($yoe, 100));
        $mp = intdiv(5 * $doy + 2, 153);
        $d = $doy - intdiv(153 * $mp + 2, 5) + 1;
        $m = $mp + ($mp < 10 ? 3 : -9);
        return [$m <= 2 ? $y + 1 : $y, $m, $d];
    }

    /** 曜日（0=日 … 6=土） */
    public static function dow(int $z): int
    {
        return (($z % 7) + 7 + 4) % 7;
    }

    /** DateTimeInterface → 通し番号（時刻・タイムゾーンは無視し、その日付の年月日だけを見る） */
    public static function toSerial(DateTimeInterface $date): int
    {
        return self::serial((int) $date->format('Y'), (int) $date->format('n'), (int) $date->format('j'));
    }

    /** 通し番号 → DateTimeImmutable（UTC の 0 時） */
    public static function fromSerial(int $z): DateTimeImmutable
    {
        list($y, $m, $d) = self::ymd($z);
        return self::make($y, $m, $d);
    }

    public static function make(int $y, int $m, int $d): DateTimeImmutable
    {
        return new DateTimeImmutable(sprintf('%04d-%02d-%02d 00:00:00', $y, $m, $d), new DateTimeZone('UTC'));
    }
}
