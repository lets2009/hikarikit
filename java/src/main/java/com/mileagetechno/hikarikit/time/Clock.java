package com.mileagetechno.hikarikit.time;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/** 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。関数 id {@code time.clock.*}。 */
public final class Clock {
    private Clock() {
    }

    /** 時刻の上限（47:59 を 0:00 からの分で）。勤怠など他のモジュールが使う内部の値。 */
    public static final int CLOCK_MAX = 2879;
    /** addMinutes の分の絶対値の上限（超えたら RANGE） */
    static final long ADD_LIMIT = 10000000L;

    /** {@code HH:MM}（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は INVALID、時が 48 以上は RANGE。（内部用。勤怠が使う） */
    public static int clockMinutes(String text) {
        if (text.length() != 5 || text.charAt(2) != ':' || !TimeText.digits(text.substring(0, 2))
                || !TimeText.digits(text.substring(3))) {
            throw HikariKitError.invalidMsg("HH:MM の形ではありません", TimeErrorCodes.CLOCK_FORMAT);
        }
        int h = Integer.parseInt(text.substring(0, 2));
        int m = Integer.parseInt(text.substring(3));
        if (m > 59) {
            throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59);
        }
        if (h > 47) {
            throw HikariKitError.range("時は 00〜47 です", TimeErrorCodes.CLOCK_HOUR_OUT_OF_RANGE);
        }
        return h * 60 + m;
    }

    /** 0:00 からの分 → {@code HH:MM}（内部用。勤怠が使う） */
    public static String formatClock(int t) {
        return TimeText.pad2(t / 60) + ":" + TimeText.pad2(t % 60);
    }

    /**
     * 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を {@code HH:MM} にする。
     * 読めない形は PARSE、分が 60 以上は INVALID、時が 48 以上は RANGE。午前・午後は 0〜11 時。
     */
    public static String parse(String text) {
        try {
            return implParse(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_PARSE, new Object[] {text});
        }
    }

    private static String implParse(String text) {
        String s = TimeText.readText(text);
        int ampm = -1;
        if (s.startsWith("午前")) {
            ampm = 0;
            s = s.substring(2);
        } else if (s.startsWith("午後")) {
            ampm = 1;
            s = s.substring(2);
        }
        int hh;
        int m;
        int colon = s.indexOf(':');
        int jiPos = s.indexOf('時');
        if (colon >= 0) {
            String h = s.substring(0, colon);
            String mm = s.substring(colon + 1);
            if (!(h.length() >= 1 && h.length() <= 2 && TimeText.digits(h) && mm.length() == 2 && TimeText.digits(mm))) {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
            }
            hh = Integer.parseInt(h);
            m = Integer.parseInt(mm);
        } else if (jiPos >= 0) {
            String h = s.substring(0, jiPos);
            String rest = s.substring(jiPos + 1);
            if (!(h.length() >= 1 && h.length() <= 2 && TimeText.digits(h))) {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
            }
            hh = Integer.parseInt(h);
            if (rest.isEmpty()) {
                m = 0;
            } else if (rest.equals("半")) {
                m = 30;
            } else if (rest.endsWith("分") && rest.length() - 1 >= 1 && rest.length() - 1 <= 2
                    && TimeText.digits(rest.substring(0, rest.length() - 1))) {
                m = Integer.parseInt(rest.substring(0, rest.length() - 1));
            } else {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
            }
        } else if (s.length() == 4 && TimeText.digits(s) && ampm < 0) {
            hh = Integer.parseInt(s.substring(0, 2));
            m = Integer.parseInt(s.substring(2));
        } else {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
        }
        if (m > 59) {
            throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59);
        }
        if (ampm >= 0) {
            if (hh > 11) {
                throw HikariKitError.invalidMsg("午前・午後は 0〜11 時です", TimeErrorCodes.BAD_AMPM_HOUR);
            }
            hh += 12 * ampm;
        } else if (hh > 47) {
            throw HikariKitError.range("時は 00〜47 です", TimeErrorCodes.CLOCK_HOUR_OUT_OF_RANGE);
        }
        return formatClock(hh * 60 + m);
    }

    /** 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。 */
    public static String format(String time, int style) {
        try {
            return implFormat(time, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_FORMAT, new Object[] {time, style});
        }
    }

    private static String implFormat(String time, int style) {
        if (style < 0 || style > 4) {
            throw HikariKitError.invalidMsg("書き方の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        int t = clockMinutes(time);
        int h = t / 60;
        int m = t % 60;
        switch (style) {
            case 0:
                return TimeText.pad2(h) + ":" + TimeText.pad2(m);
            case 1:
                return h + ":" + TimeText.pad2(m);
            case 2:
                return h + "時" + m + "分";
            case 3:
                if (m == 0) {
                    return h + "時";
                }
                if (m == 30) {
                    return h + "時半";
                }
                return h + "時" + m + "分";
            default:
                if (h >= 24) {
                    throw HikariKitError.range("午前・午後は 24 時未満だけです", TimeErrorCodes.AMPM_NOT_ALLOWED);
                }
                return (h < 12 ? "午前" : "午後") + (h % 12) + "時" + m + "分";
        }
    }

    /** 時刻を 0:00 からの分にする（00:00〜47:59）。 */
    public static int toMinutes(String time) {
        try {
            return implToMinutes(time);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_TO_MINUTES, new Object[] {time});
        }
    }

    private static int implToMinutes(String time) {
        return clockMinutes(time);
    }

    /** 0:00 からの分（0〜2879）を時刻にする。外は RANGE。 */
    public static String fromMinutes(long minutes) {
        try {
            return implFromMinutes(minutes);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_FROM_MINUTES, new Object[] {minutes});
        }
    }

    private static String implFromMinutes(long minutes) {
        if (minutes < 0 || minutes > CLOCK_MAX) {
            throw HikariKitError.range("分は 0〜2879 です", TimeErrorCodes.CLOCK_RESULT_OUT_OF_RANGE);
        }
        return formatClock((int) minutes);
    }

    /** 2 つの時刻の間の分。overnight が false で終了が前なら INVALID、true なら翌日とみなす。 */
    public static int diffMinutes(String fromTime, String toTime, boolean overnight) {
        try {
            return implDiffMinutes(fromTime, toTime, overnight);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_DIFF_MINUTES, new Object[] {fromTime, toTime, overnight});
        }
    }

    private static int implDiffMinutes(String fromTime, String toTime, boolean overnight) {
        int x = clockMinutes(fromTime);
        int y = clockMinutes(toTime);
        if (y < x) {
            if (!overnight) {
                throw HikariKitError.invalidMsg("終了が開始より前です", TimeErrorCodes.TIME_PERIOD_REVERSED);
            }
            return y + 1440 - x;
        }
        return y - x;
    }

    /** 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら RANGE。 */
    public static String addMinutes(String time, long minutes) {
        try {
            return implAddMinutes(time, minutes);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_ADD_MINUTES, new Object[] {time, minutes});
        }
    }

    private static String implAddMinutes(String time, long minutes) {
        int t = clockMinutes(time);
        if (minutes > ADD_LIMIT || minutes < -ADD_LIMIT) {
            throw HikariKitError.range("分が大きすぎます", TimeErrorCodes.ADD_MINUTES_TOO_LARGE);
        }
        long r = t + minutes;
        if (r < 0 || r > CLOCK_MAX) {
            throw HikariKitError.range("結果が 00:00〜47:59 の外です", TimeErrorCodes.CLOCK_RESULT_OUT_OF_RANGE);
        }
        return formatClock((int) r);
    }

    /** 2 つの時間帯の重なる分。開始が終了より後なら INVALID。 */
    public static int overlapMinutes(String aFrom, String aTo, String bFrom, String bTo) {
        try {
            return implOverlapMinutes(aFrom, aTo, bFrom, bTo);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_OVERLAP_MINUTES, new Object[] {aFrom, aTo, bFrom, bTo});
        }
    }

    private static int implOverlapMinutes(String aFrom, String aTo, String bFrom, String bTo) {
        int x1 = clockMinutes(aFrom);
        int x2 = clockMinutes(aTo);
        int y1 = clockMinutes(bFrom);
        int y2 = clockMinutes(bTo);
        if (x1 > x2 || y1 > y2) {
            throw HikariKitError.invalidMsg("開始が終了より後です", TimeErrorCodes.TIME_PERIOD_REVERSED);
        }
        return Math.max(0, Math.min(x2, y2) - Math.max(x1, y1));
    }
}
