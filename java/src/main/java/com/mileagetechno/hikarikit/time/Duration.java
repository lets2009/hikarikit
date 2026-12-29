package com.mileagetechno.hikarikit.time;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;

/** 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。関数 id {@code time.duration.*}。 */
public final class Duration {
    private Duration() {
    }

    /** 時間の上限（99999 時間 59 分）。勤怠などが使う内部の値。 */
    public static final long DUR_MAX = 5999999L;
    /** 秒の上限 */
    static final long SEC_MAX = (DUR_MAX + 1) * 60 - 1;

    private static long pow10(int k) {
        long v = 1;
        for (int i = 0; i < k; i++) {
            v *= 10;
        }
        return v;
    }

    /** 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に RANGE）。 */
    private static long durationMinutes(String text) {
        String s = TimeText.readText(text);
        int colon = s.indexOf(':');
        if (colon >= 0) {
            String h = s.substring(0, colon);
            String mm = s.substring(colon + 1);
            if (!(h.length() >= 1 && h.length() <= 5 && TimeText.digits(h) && mm.length() == 2 && TimeText.digits(mm))) {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
            }
            if (Integer.parseInt(mm) > 59) {
                throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59);
            }
            return Long.parseLong(h) * 60 + Integer.parseInt(mm);
        }
        int jk = s.indexOf("時間");
        if (jk >= 0) {
            String hp = s.substring(0, jk);
            String rest = s.substring(jk + 2);
            int dot = hp.indexOf('.');
            if (dot >= 0) {
                String ip = hp.substring(0, dot);
                String fp = hp.substring(dot + 1);
                if (!rest.isEmpty() || !TimeText.digits(ip) || ip.length() > 5 || !TimeText.digits(fp)) {
                    throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
                }
                if (fp.length() > 4) {
                    throw HikariKitError.invalidMsg("小数点以下は 4 桁までです", BizcoreErrorCodes.TOO_MANY_DECIMALS);
                }
                long d = pow10(fp.length());
                long num = (Long.parseLong(ip) * d + Long.parseLong(fp)) * 60;
                if (num % d != 0) {
                    throw HikariKitError.invalidMsg("分で割り切れません（丸めるなら from_decimal）", TimeErrorCodes.NOT_WHOLE_MINUTE);
                }
                return num / d;
            }
            if (!(TimeText.digits(hp) && hp.length() <= 5)) {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
            }
            long h = Long.parseLong(hp);
            if (rest.isEmpty()) {
                return h * 60;
            }
            if (rest.equals("半")) {
                return h * 60 + 30;
            }
            if (rest.endsWith("分") && rest.length() - 1 >= 1 && rest.length() - 1 <= 2
                    && TimeText.digits(rest.substring(0, rest.length() - 1))) {
                int m = Integer.parseInt(rest.substring(0, rest.length() - 1));
                if (m > 59) {
                    throw HikariKitError.invalidMsg("分は 0〜59 です", TimeErrorCodes.MINUTE_OVER_59);
                }
                return h * 60 + m;
            }
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
        }
        if (s.endsWith("分") && s.length() - 1 >= 1 && s.length() - 1 <= 7 && TimeText.digits(s.substring(0, s.length() - 1))) {
            long v = Long.parseLong(s.substring(0, s.length() - 1));
            if (v > DUR_MAX) {
                throw HikariKitError.range("時間が大きすぎます", TimeErrorCodes.DURATION_OUT_OF_RANGE);
            }
            return v;
        }
        throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
    }

    /**
     * 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
     * 読めない形は PARSE、小数が分で割り切れないものは INVALID、99999 時間 59 分の外は RANGE。
     */
    public static int parse(String text) {
        try {
            return implParse(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_PARSE, new Object[] {text});
        }
    }

    private static int implParse(String text) {
        return (int) durationMinutes(text); // 範囲の外（99999 時間 59 分より大きい）は durationMinutes が RANGE にする
    }

    /** 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。 */
    public static String format(long minutes, int style) {
        try {
            return implFormat(minutes, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_FORMAT, new Object[] {minutes, style});
        }
    }

    private static String implFormat(long minutes, int style) {
        if (style < 0 || style > 3) {
            throw HikariKitError.invalidMsg("書き方の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        if (minutes < 0 || minutes > DUR_MAX) {
            throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE);
        }
        long h = minutes / 60;
        long m = minutes % 60;
        switch (style) {
            case 0:
                return h + ":" + TimeText.pad2(m);
            case 1:
                return TimeText.pad2(h) + ":" + TimeText.pad2(m);
            case 2:
                return h + "時間" + m + "分";
            default:
                if (h == 0) {
                    return m + "分";
                }
                return m == 0 ? h + "時間" : h + "時間" + m + "分";
        }
    }

    /** 分を小数の時間にする（例: 465 分 → {@code 7.75}）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）。 */
    public static String toDecimal(long minutes, int digits, int mode) {
        try {
            return implToDecimal(minutes, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_TO_DECIMAL, new Object[] {minutes, digits, mode});
        }
    }

    private static String implToDecimal(long minutes, int digits, int mode) {
        Num.checkRoundMode(mode);
        if (digits < 0 || digits > 4) {
            throw HikariKitError.invalidMsg("桁数は 0〜4 です", TimeErrorCodes.BAD_DECIMAL_DIGITS);
        }
        if (minutes < 0 || minutes > DUR_MAX) {
            throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE);
        }
        long d = pow10(digits);
        long v = Num.roundDiv(minutes * d, 60L, mode);
        if (digits == 0) {
            return Long.toString(v);
        }
        String f = Long.toString(v % d);
        StringBuilder sb = new StringBuilder();
        sb.append(v / d).append('.');
        for (int i = f.length(); i < digits; i++) {
            sb.append('0');
        }
        return sb.append(f).toString();
    }

    /** 小数の時間（{@code 7.75}。全角数字も読む）を分にする。小数点以下は 4 桁まで。 */
    public static int fromDecimal(String text, int mode) {
        try {
            return implFromDecimal(text, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_FROM_DECIMAL, new Object[] {text, mode});
        }
    }

    private static int implFromDecimal(String text, int mode) {
        Num.checkRoundMode(mode);
        String s = TimeText.readText(text);
        int dotAt = s.indexOf('.');
        String ip = dotAt >= 0 ? s.substring(0, dotAt) : s;
        String fp = dotAt >= 0 ? s.substring(dotAt + 1) : "";
        boolean dot = dotAt >= 0;
        if (!TimeText.digits(ip) || (dot && !TimeText.digits(fp))) {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
        }
        if (fp.length() > 4) {
            throw HikariKitError.invalidMsg("小数点以下は 4 桁までです", BizcoreErrorCodes.TOO_MANY_DECIMALS);
        }
        if (ip.length() > 5) {
            throw HikariKitError.range("時間が大きすぎます", TimeErrorCodes.DURATION_OUT_OF_RANGE);
        }
        long d = pow10(fp.length());
        long v = Num.roundDiv((Long.parseLong(ip) * d + (dot ? Long.parseLong(fp) : 0L)) * 60, d, mode);
        return (int) v;
    }

    /** {@code H:MM:SS} を秒にする（全角数字も読む）。読めない形は PARSE、分・秒が 60 以上は INVALID。 */
    public static int hmsToSeconds(String text) {
        try {
            return implHmsToSeconds(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_HMS_TO_SECONDS, new Object[] {text});
        }
    }

    private static int implHmsToSeconds(String text) {
        String s = TimeText.readText(text);
        int c1 = s.indexOf(':');
        int c2 = c1 >= 0 ? s.indexOf(':', c1 + 1) : -1;
        if (c1 < 0 || c2 < 0 || s.indexOf(':', c2 + 1) >= 0) {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
        }
        String h = s.substring(0, c1);
        String m = s.substring(c1 + 1, c2);
        String sec = s.substring(c2 + 1);
        if (!(h.length() >= 1 && h.length() <= 5 && TimeText.digits(h) && m.length() == 2 && TimeText.digits(m)
                && sec.length() == 2 && TimeText.digits(sec))) {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE);
        }
        int mi = Integer.parseInt(m);
        int se = Integer.parseInt(sec);
        if (mi > 59 || se > 59) {
            throw HikariKitError.invalidMsg("分・秒は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59);
        }
        return (int) (Long.parseLong(h) * 3600 + mi * 60L + se);
    }

    /** 秒を {@code H:MM:SS} にする。0〜359,999,999 秒の外は RANGE。 */
    public static String secondsToHms(long seconds) {
        try {
            return implSecondsToHms(seconds);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_SECONDS_TO_HMS, new Object[] {seconds});
        }
    }

    private static String implSecondsToHms(long seconds) {
        if (seconds < 0 || seconds > SEC_MAX) {
            throw HikariKitError.range("秒は 0〜359999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE);
        }
        return (seconds / 3600) + ":" + TimeText.pad2(seconds / 60 % 60) + ":" + TimeText.pad2(seconds % 60);
    }

    /** 分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。 */
    public static long roundMinutes(long minutes, int unit, int mode) {
        try {
            return implRoundMinutes(minutes, unit, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_ROUND_MINUTES, new Object[] {minutes, unit, mode});
        }
    }

    private static long implRoundMinutes(long minutes, int unit, int mode) {
        Num.checkRoundMode(mode);
        if (unit < 1 || unit > 1440) {
            throw HikariKitError.invalidMsg("単位は 1〜1440 分です", TimeErrorCodes.BAD_ROUND_UNIT);
        }
        if (minutes < 0 || minutes > DUR_MAX) {
            throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE);
        }
        return Num.roundDiv(minutes, (long) unit, mode) * unit;
    }
}
