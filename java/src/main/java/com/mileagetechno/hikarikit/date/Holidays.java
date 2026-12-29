package com.mileagetechno.hikarikit.date;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.Objects;

/**
 * 日本の祝日・休日。
 *
 * <p>対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
 * 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。</p>
 *
 * <p>名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。</p>
 */
public final class Holidays {

    public static final int MIN_YEAR = 1955;
    public static final int MAX_YEAR = 2099;

    private static final LocalDate FURIKAE_START = LocalDate.of(1973, 4, 12);
    private static final LocalDate KOKUMIN_START = LocalDate.of(1985, 12, 27);
    private static final LocalDate LAW_2007 = LocalDate.of(2007, 1, 1);

    private Holidays() {
    }

    /** 祝日・休日の名称。祝日でなければ null。範囲外は {@link HikariKitDateException}（RANGE） */
    public static String nameOf(LocalDate date) {
        try {
            return implNameOf(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_HOLIDAYS_NAME_OF, new Object[] {date});
        }
    }

    private static String implNameOf(LocalDate date) {
        Objects.requireNonNull(date, "date");
        checkRange(date);
        String name = national(date);
        if (name != null) {
            return name;
        }
        // 振替休日
        if (!date.isBefore(LAW_2007.plusDays(1))) {
            for (LocalDate k = date.minusDays(1); national(k) != null; k = k.minusDays(1)) {
                if (k.getDayOfWeek() == DayOfWeek.SUNDAY && !k.isBefore(LAW_2007)) {
                    return "休日";
                }
            }
        }
        LocalDate prev = date.minusDays(1);
        if (!prev.isBefore(FURIKAE_START) && prev.isBefore(LAW_2007)
                && prev.getDayOfWeek() == DayOfWeek.SUNDAY && national(prev) != null) {
            return "休日";
        }
        // 国民の休日
        if (!date.isBefore(KOKUMIN_START) && national(prev) != null && national(date.plusDays(1)) != null) {
            if (!date.isBefore(LAW_2007) || date.getDayOfWeek() != DayOfWeek.SUNDAY) {
                return "休日";
            }
        }
        return null;
    }

    /** 祝日・休日なら true。範囲外は {@link HikariKitDateException}（RANGE） */
    public static boolean isHoliday(LocalDate date) {
        try {
            return implIsHoliday(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_HOLIDAYS_IS_HOLIDAY, new Object[] {date});
        }
    }

    private static boolean implIsHoliday(LocalDate date) {
        return nameOf(date) != null;
    }

    private static void checkRange(LocalDate date) {
        if (date.getYear() < MIN_YEAR || date.getYear() > MAX_YEAR) {
            throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE,
                    "祝日は " + MIN_YEAR + "〜" + MAX_YEAR + " 年だけ扱えます");
        }
    }

    private static int nthMonday(int y, int m, int n) {
        return LocalDate.of(y, m, 1).with(TemporalAdjusters.dayOfWeekInMonth(n, DayOfWeek.MONDAY)).getDayOfMonth();
    }

    /** 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て） */
    static int vernalEquinox(int y) {
        if (y <= 1979) {
            return (int) (20.8357 + 0.242194 * (y - 1980) - (y - 1983) / 4);
        }
        return (int) (20.8431 + 0.242194 * (y - 1980) - (y - 1980) / 4);
    }

    /** 秋分日 */
    static int autumnalEquinox(int y) {
        if (y <= 1979) {
            return (int) (23.2588 + 0.242194 * (y - 1980) - (y - 1983) / 4);
        }
        return (int) (23.2488 + 0.242194 * (y - 1980) - (y - 1980) / 4);
    }

    /** 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null */
    private static String national(LocalDate date) {
        int y = date.getYear();
        if (y < MIN_YEAR || y > MAX_YEAR) {
            return null;
        }
        int d = date.getDayOfMonth();
        switch (date.getMonthValue()) {
            case 1:
                if (d == 1) {
                    return "元日";
                }
                if (y <= 1999 ? d == 15 : d == nthMonday(y, 1, 2)) {
                    return "成人の日";
                }
                break;
            case 2:
                if (d == 11 && y >= 1967) {
                    return "建国記念の日";
                }
                if (d == 23 && y >= 2020) {
                    return "天皇誕生日";
                }
                if (y == 1989 && d == 24) {
                    return "大喪の礼";
                }
                break;
            case 3:
                if (d == vernalEquinox(y)) {
                    return "春分の日";
                }
                break;
            case 4:
                if (d == 29) {
                    return y <= 1988 ? "天皇誕生日" : (y <= 2006 ? "みどりの日" : "昭和の日");
                }
                if (y == 1959 && d == 10) {
                    return "結婚の儀";
                }
                break;
            case 5:
                if (d == 3) {
                    return "憲法記念日";
                }
                if (d == 4 && y >= 2007) {
                    return "みどりの日";
                }
                if (d == 5) {
                    return "こどもの日";
                }
                if (y == 2019 && d == 1) {
                    return "休日（祝日扱い）";
                }
                break;
            case 6:
                if (y == 1993 && d == 9) {
                    return "結婚の儀";
                }
                break;
            case 7:
                if (y == 2020) {
                    return d == 23 ? "海の日" : d == 24 ? "スポーツの日" : null;
                }
                if (y == 2021) {
                    return d == 22 ? "海の日" : d == 23 ? "スポーツの日" : null;
                }
                if (y >= 1996 && y <= 2002 && d == 20) {
                    return "海の日";
                }
                if (y >= 2003 && d == nthMonday(y, 7, 3)) {
                    return "海の日";
                }
                break;
            case 8:
                if (y == 2020) {
                    return d == 10 ? "山の日" : null;
                }
                if (y == 2021) {
                    return d == 8 ? "山の日" : null;
                }
                if (y >= 2016 && d == 11) {
                    return "山の日";
                }
                break;
            case 9:
                if (d == autumnalEquinox(y)) {
                    return "秋分の日";
                }
                if (y >= 1966 && y <= 2002 && d == 15) {
                    return "敬老の日";
                }
                if (y >= 2003 && d == nthMonday(y, 9, 3)) {
                    return "敬老の日";
                }
                break;
            case 10:
                if (y == 2020 || y == 2021) {
                    break; // 五輪の年は 7 月へ移動
                }
                if (y >= 1966 && y <= 1999 && d == 10) {
                    return "体育の日";
                }
                if (y >= 2000 && d == nthMonday(y, 10, 2)) {
                    return y <= 2018 ? "体育の日" : y == 2019 ? "体育の日（スポーツの日）" : "スポーツの日";
                }
                if (y == 2019 && d == 22) {
                    return "休日（祝日扱い）";
                }
                break;
            case 11:
                if (d == 3) {
                    return "文化の日";
                }
                if (d == 23) {
                    return "勤労感謝の日";
                }
                if (y == 1990 && d == 12) {
                    return "即位礼正殿の儀";
                }
                break;
            default: // 12 月（月は 1〜12 だけ）
                if (d == 23 && y >= 1989 && y <= 2018) {
                    return "天皇誕生日";
                }
                break;
        }
        return null;
    }
}
