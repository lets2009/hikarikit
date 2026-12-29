<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalendar;

use DateTimeInterface;
use MileageTechno\HikariKit\DatesCalc\Core;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\DatesCalendar\ErrorCodes as LookCodes;

/**
 * 祝日の一覧（関数 id dates.holidays.list_year・list_range・next_holiday）。
 * 1955〜2099 年だけ（外は RANGE）。結果の表は `[YYYY-MM-DD, 名前]` の行の並び。
 */
final class HolidayList
{
    private function __construct()
    {
    }

    /** @return string[][] */
    private static function rows(int $a, int $b): array
    {
        $rows = [];
        for ($n = $a; $n <= $b; $n++) {
            $h = Core::holidayName($n);
            if ($h !== null) {
                $rows[] = [Core::fmtDate($n), $h];
                if (count($rows) > Core::LIST_LIMIT) {
                    throw Core::rangeError('日付が範囲外です', DatesCalcErrorCodes::LIST_TOO_LONG);
                }
            }
        }
        return $rows;
    }

    /**
     * その年の祝日の表（振替休日・国民の休日を含む）。
     *
     * @return string[][]
     */
    public static function listYear(int $year): array
    {
        try {
            if ($year < Core::HOL_MIN || $year > Core::HOL_MAX) {
                throw Core::rangeError('日付が範囲外です', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
            }
            return self::rows(Core::toOrd($year, 1, 1), Core::toOrd($year, 12, 31));
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HOLIDAYS_LIST_YEAR, [$year]);
        }
    }

    /** @return string[][] */
    public static function listRange(DateTimeInterface $from, DateTimeInterface $to): array
    {
        try {
            $a = Core::ordOf($from);
            $b = Core::ordOf($to);
            foreach ([$a, $b] as $n) {
                $y = Core::fromOrd($n)[0];
                if ($y < Core::HOL_MIN || $y > Core::HOL_MAX) {
                    throw Core::rangeError('日付が範囲外です', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
                }
            }
            return self::rows($a, $b);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HOLIDAYS_LIST_RANGE, [$from, $to]);
        }
    }

    /**
     * その日より後の最初の祝日（`[YYYY-MM-DD, 名前]`）。2099 年を超えるなら RANGE。
     *
     * @return string[]
     */
    public static function nextHoliday(DateTimeInterface $date): array
    {
        try {
            $n = Core::ordOf($date);
            $y = Core::fromOrd($n)[0];
            if ($y < Core::HOL_MIN || $y > Core::HOL_MAX) {
                throw Core::rangeError('日付が範囲外です', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
            }
            $last = Core::toOrd(Core::HOL_MAX, 12, 31);
            for ($c = $n + 1; $c <= $last; $c++) {
                $h = Core::holidayName($c);
                if ($h !== null) {
                    return [Core::fmtDate($c), $h];
                }
            }
            throw Core::rangeError('日付が範囲外です', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HOLIDAYS_NEXT_HOLIDAY, [$date]);
        }
    }
}
