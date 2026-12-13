package com.mileagetechno.hikarikit.time;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.datescalc.DateCore;

/** 日時（{@code YYYY-MM-DD HH:MM}）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。関数 id {@code time.datetime.*}。 */
public final class DateTime {
    private DateTime() {
    }

    /** addMinutes の分の絶対値の上限（超えたら RANGE） */
    static final long ADD_LIMIT = 10000000000L;

    /** {@code YYYY-MM-DD HH:MM}（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは INVALID。 */
    private static long parseDt(String s) {
        if (s.length() != 16 || s.charAt(10) != ' ' || s.charAt(13) != ':' || !TimeText.digits(s.substring(11, 13))
                || !TimeText.digits(s.substring(14))) {
            throw HikariKitError.invalidMsg("YYYY-MM-DD HH:MM の形ではありません");
        }
        long n = DateCore.parseIso(s.substring(0, 10));
        int h = Integer.parseInt(s.substring(11, 13));
        int m = Integer.parseInt(s.substring(14));
        if (h > 23 || m > 59) {
            throw HikariKitError.invalidMsg("時刻が不正です");
        }
        return n * 1440 + h * 60 + m;
    }

    /** 日時に分（負も可）を足す。範囲（0001-01-01 00:00〜9999-12-31 23:59）の外、または分の絶対値が 10^10 を超えたら RANGE。 */
    public static String addMinutes(String datetimeText, long minutes) {
        long t = parseDt(datetimeText);
        if (minutes > ADD_LIMIT || minutes < -ADD_LIMIT) {
            throw HikariKitError.range("分が大きすぎます");
        }
        t += minutes;
        long n = Math.floorDiv(t, 1440L);
        long hm = Math.floorMod(t, 1440L);
        if (n < DateCore.MIN_ORD || n > DateCore.MAX_ORD) {
            throw HikariKitError.range("日時が範囲の外です");
        }
        return DateCore.fmtDate((int) n) + " " + TimeText.pad2(hm / 60) + ":" + TimeText.pad2(hm % 60);
    }

    /** 2 つの日時の間の分（終了 − 開始。終了が前なら負）。 */
    public static long diffMinutes(String fromDatetime, String toDatetime) {
        long a = parseDt(fromDatetime);
        long b = parseDt(toDatetime);
        return b - a;
    }
}
