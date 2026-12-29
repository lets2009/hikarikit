<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Dates;

use DateTimeInterface;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Dates\DateErrorCodes as LookCodes;

/**
 * 日本の祝日・休日。
 *
 * 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
 * 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
 *
 * 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
 */
final class Holidays
{
    const MIN_YEAR = 1955;
    const MAX_YEAR = 2099;

    private function __construct()
    {
    }

    /** 祝日・休日の名称。祝日でなければ null。範囲外は HikariKitDateException（RANGE） */
    public static function nameOf(DateTimeInterface $date): ?string
    {
        try {
            $z = DateUtil::toSerial($date);
            $y = DateUtil::ymd($z)[0];
            if ($y < self::MIN_YEAR || $y > self::MAX_YEAR) {
                throw new HikariKitDateException(
                    HikariKitDateException::RANGE,
                    '祝日は ' . self::MIN_YEAR . '〜' . self::MAX_YEAR . ' 年だけ扱えます'
                , DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
            }
            $name = self::national($z);
            if ($name !== null) {
                return $name;
            }
            $furikaeStart = DateUtil::serial(1973, 4, 12);
            $kokuminStart = DateUtil::serial(1985, 12, 27);
            $law2007 = DateUtil::serial(2007, 1, 1);

            // 振替休日（2007 年以降: 日曜の祝日の次の平日以降）
            if ($z >= $law2007 + 1) {
                for ($k = $z - 1; self::national($k) !== null; $k--) {
                    if (DateUtil::dow($k) === 0 && $k >= $law2007) {
                        return '休日';
                    }
                }
            }
            // 振替休日（1973〜2006 年: 日曜の祝日の翌日）
            $prev = $z - 1;
            if ($prev >= $furikaeStart && $prev < $law2007 && DateUtil::dow($prev) === 0 && self::national($prev) !== null) {
                return '休日';
            }
            // 国民の休日
            if ($z >= $kokuminStart && self::national($prev) !== null && self::national($z + 1) !== null) {
                if ($z >= $law2007 || DateUtil::dow($z) !== 0) {
                    return '休日';
                }
            }
            return null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HOLIDAYS_NAME_OF, [$date]);
        }
    }

    /** 祝日・休日なら true。範囲外は HikariKitDateException（RANGE） */
    public static function isHoliday(DateTimeInterface $date): bool
    {
        try {
            return self::nameOf($date) !== null;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_HOLIDAYS_IS_HOLIDAY, [$date]);
        }
    }

    /** 第 n 月曜日の日 */
    private static function nthMonday(int $y, int $m, int $n): int
    {
        $dow = DateUtil::dow(DateUtil::serial($y, $m, 1));
        return 1 + (8 - $dow) % 7 + 7 * ($n - 1);
    }

    /** 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て） */
    public static function vernalEquinox(int $y): int
    {
        if ($y <= 1979) {
            return (int) (20.8357 + 0.242194 * ($y - 1980) - intdiv($y - 1983, 4));
        }
        return (int) (20.8431 + 0.242194 * ($y - 1980) - intdiv($y - 1980, 4));
    }

    /** 秋分日 */
    public static function autumnalEquinox(int $y): int
    {
        if ($y <= 1979) {
            return (int) (23.2588 + 0.242194 * ($y - 1980) - intdiv($y - 1983, 4));
        }
        return (int) (23.2488 + 0.242194 * ($y - 1980) - intdiv($y - 1980, 4));
    }

    /** 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null */
    private static function national(int $z): ?string
    {
        list($y, $m, $d) = DateUtil::ymd($z);
        if ($y < self::MIN_YEAR || $y > self::MAX_YEAR) {
            return null;
        }
        switch ($m) {
            case 1:
                if ($d === 1) {
                    return '元日';
                }
                if ($y <= 1999 ? $d === 15 : $d === self::nthMonday($y, 1, 2)) {
                    return '成人の日';
                }
                break;
            case 2:
                if ($d === 11 && $y >= 1967) {
                    return '建国記念の日';
                }
                if ($d === 23 && $y >= 2020) {
                    return '天皇誕生日';
                }
                if ($y === 1989 && $d === 24) {
                    return '大喪の礼';
                }
                break;
            case 3:
                if ($d === self::vernalEquinox($y)) {
                    return '春分の日';
                }
                break;
            case 4:
                if ($d === 29) {
                    return $y <= 1988 ? '天皇誕生日' : ($y <= 2006 ? 'みどりの日' : '昭和の日');
                }
                if ($y === 1959 && $d === 10) {
                    return '結婚の儀';
                }
                break;
            case 5:
                if ($d === 3) {
                    return '憲法記念日';
                }
                if ($d === 4 && $y >= 2007) {
                    return 'みどりの日';
                }
                if ($d === 5) {
                    return 'こどもの日';
                }
                if ($y === 2019 && $d === 1) {
                    return '休日（祝日扱い）';
                }
                break;
            case 6:
                if ($y === 1993 && $d === 9) {
                    return '結婚の儀';
                }
                break;
            case 7:
                if ($y === 2020) {
                    return $d === 23 ? '海の日' : ($d === 24 ? 'スポーツの日' : null);
                }
                if ($y === 2021) {
                    return $d === 22 ? '海の日' : ($d === 23 ? 'スポーツの日' : null);
                }
                if ($y >= 1996 && $y <= 2002 && $d === 20) {
                    return '海の日';
                }
                if ($y >= 2003 && $d === self::nthMonday($y, 7, 3)) {
                    return '海の日';
                }
                break;
            case 8:
                if ($y === 2020) {
                    return $d === 10 ? '山の日' : null;
                }
                if ($y === 2021) {
                    return $d === 8 ? '山の日' : null;
                }
                if ($y >= 2016 && $d === 11) {
                    return '山の日';
                }
                break;
            case 9:
                if ($d === self::autumnalEquinox($y)) {
                    return '秋分の日';
                }
                if ($y >= 1966 && $y <= 2002 && $d === 15) {
                    return '敬老の日';
                }
                if ($y >= 2003 && $d === self::nthMonday($y, 9, 3)) {
                    return '敬老の日';
                }
                break;
            case 10:
                if ($y === 2020 || $y === 2021) {
                    break; // 五輪の年は 7 月へ移動
                }
                if ($y >= 1966 && $y <= 1999 && $d === 10) {
                    return '体育の日';
                }
                if ($y >= 2000 && $d === self::nthMonday($y, 10, 2)) {
                    return $y <= 2018 ? '体育の日' : ($y === 2019 ? '体育の日（スポーツの日）' : 'スポーツの日');
                }
                if ($y === 2019 && $d === 22) {
                    return '休日（祝日扱い）';
                }
                break;
            case 11:
                if ($d === 3) {
                    return '文化の日';
                }
                if ($d === 23) {
                    return '勤労感謝の日';
                }
                if ($y === 1990 && $d === 12) {
                    return '即位礼正殿の儀';
                }
                break;
            case 12:
                if ($d === 23 && $y >= 1989 && $y <= 2018) {
                    return '天皇誕生日';
                }
                break;
            default:
                break;
        }
        return null;
    }
}
