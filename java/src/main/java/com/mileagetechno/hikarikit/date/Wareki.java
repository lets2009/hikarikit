package com.mileagetechno.hikarikit.date;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.time.LocalDate;
import java.util.Objects;

import com.mileagetechno.hikarikit.ComErrorCodes;

/**
 * 和暦（元号）の変換。
 *
 * <p>対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
 * 標準の {@code java.time.chrono.JapaneseDate} と違い、「元年」表記・英字表記・
 * 全角入力の読み取り・元号の期間外の厳密なエラーに対応する。</p>
 */
public final class Wareki {

    /** 書式 */
    public enum Style {
        /** 令和元年5月1日 */
        KANJI,
        /** 令和1年5月1日 */
        KANJI_NUM,
        /** R1.5.1 */
        ALPHA,
        /** R01.05.01 */
        ALPHA_PAD
    }

    /** 扱う最初の日 */
    public static final LocalDate MIN_DATE = LocalDate.of(1873, 1, 1);

    private static final Era[] ERAS = Era.values();
    private static final String[] SHORT_KANJI = {"明", "大", "昭", "平", "令"};

    private Wareki() {
    }

    /** 日付の元号。範囲外は {@link HikariKitDateException}（RANGE） */
    public static Era eraOf(LocalDate date) {
        Objects.requireNonNull(date, "date");
        if (date.isBefore(MIN_DATE)) {
            throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.WAREKI_OUT_OF_RANGE, "1873-01-01 より前は扱えません");
        }
        for (int i = ERAS.length - 1; i > 0; i--) {
            if (!date.isBefore(ERAS[i].start())) {
                return ERAS[i];
            }
        }
        return ERAS[0]; // MIN_DATE 以後なので最初の元号
    }

    /** 和暦の年（元年は 1） */
    public static int eraYear(LocalDate date) {
        return date.getYear() - eraOf(date).start().getYear() + 1;
    }

    /**
     * 元号・和暦年・月・日 → 日付。
     * その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
     */
    public static LocalDate toDate(Era era, int eraYear, int month, int day) {
        Objects.requireNonNull(era, "era");
        if (eraYear < 1 || eraYear > 9999 - era.start().getYear() + 1) {
            throw invalid(DateErrorCodes.BAD_ERA_YEAR, "和暦の年が不正です");
        }
        int y = era.start().getYear() + eraYear - 1;
        if (month < 1 || month > 12 || day < 1 || day > DateUtil.daysInMonth(y, month)) {
            throw invalid(ComErrorCodes.NO_SUCH_DATE, "存在しない日付です");
        }
        LocalDate d = LocalDate.of(y, month, day);
        if (d.isBefore(MIN_DATE)) {
            throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.WAREKI_OUT_OF_RANGE, "1873-01-01 より前は扱えません");
        }
        if (eraOf(d) != era) {
            throw invalid(DateErrorCodes.OUTSIDE_ERA, era.kanji() + "の期間外です");
        }
        return d;
    }

    /** 和暦の文字列にする */
    public static String format(LocalDate date, Style style) {
        try {
            return implFormat(date, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_WAREKI_FORMAT, new Object[] {date, style == null ? null : (Object) Integer.valueOf(style.ordinal())});
        }
    }

    private static String implFormat(LocalDate date, Style style) {
        Objects.requireNonNull(style, "style");
        Era era = eraOf(date);
        int ey = eraYear(date);
        int m = date.getMonthValue();
        int d = date.getDayOfMonth();
        switch (style) {
            case KANJI:
                return era.kanji() + (ey == 1 ? "元" : String.valueOf(ey)) + "年" + m + "月" + d + "日";
            case KANJI_NUM:
                return era.kanji() + ey + "年" + m + "月" + d + "日";
            case ALPHA:
                return era.letter() + "" + ey + "." + m + "." + d;
            default: // ALPHA_PAD
                return String.format(java.util.Locale.ROOT, "%c%02d.%02d.%02d", era.letter(), ey, m, d);
        }
    }

    /** {@link Style#KANJI} で文字列にする */
    public static String format(LocalDate date) {
        return format(date, Style.KANJI);
    }

    /**
     * 和暦の文字列を読む。
     * <pre>
     * 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
     * R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
     * </pre>
     * 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
     */
    public static LocalDate parse(String text) {
        try {
            return implParse(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_WAREKI_PARSE, new Object[] {text});
        }
    }

    private static LocalDate implParse(String text) {
        if (text == null) {
            throw parseError(null);
        }
        String s = normalize(text);
        if (s.matches("[1-5][0-9]{6}")) {
            // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
            s = ERAS[s.charAt(0) - '1'].letter() + s.substring(1, 3) + "." + s.substring(3, 5) + "." + s.substring(5, 7);
        }
        int[] pos = {0};

        Era era = null;
        for (Era e : ERAS) {
            if (s.startsWith(e.kanji())) {
                era = e;
                pos[0] = e.kanji().length();
                break;
            }
        }
        for (int i = 0; era == null && i < ERAS.length; i++) {
            if (s.startsWith(SHORT_KANJI[i])) {
                era = ERAS[i];
                pos[0] = 1;
            }
        }
        if (era == null && !s.isEmpty()) {
            char c = Character.toUpperCase(s.charAt(0));
            for (Era e : ERAS) {
                if (c == e.letter() && s.charAt(0) < 0x80) {
                    era = e;
                    pos[0] = 1;
                    break;
                }
            }
        }
        if (era == null) {
            throw parseError(text);
        }

        int ey;
        if (s.startsWith("元", pos[0])) {
            ey = 1;
            pos[0]++;
        } else {
            ey = readNumber(s, pos, text);
        }
        int sep1 = readSeparator(s, pos, '年');
        if (sep1 == 0) {
            throw parseError(text);
        }
        int m = readNumber(s, pos, text);
        int sep2 = readSeparator(s, pos, '月');
        if (sep2 == 0 || sep1 != sep2) {
            throw parseError(text);
        }
        int d = readNumber(s, pos, text);
        if (sep1 == 1 && s.startsWith("日", pos[0])) {
            pos[0]++;
        }
        if (pos[0] != s.length()) {
            throw parseError(text);
        }
        return toDate(era, ey, m, d);
    }

    /** 全角英数記号→半角、空白を除く */
    private static String normalize(String text) {
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　') {
                continue;
            }
            if (c >= '！' && c <= '～') {
                c = (char) (c - 0xFF01 + 0x21);
            }
            sb.append(c);
        }
        return sb.toString();
    }

    private static int readNumber(String s, int[] pos, String original) {
        int p = pos[0];
        int v = 0;
        int n = 0;
        while (p < s.length() && s.charAt(p) >= '0' && s.charAt(p) <= '9') {
            if (n >= 4) {
                throw parseError(original);
            }
            v = v * 10 + (s.charAt(p) - '0');
            p++;
            n++;
        }
        if (n == 0) {
            throw parseError(original);
        }
        pos[0] = p;
        return v;
    }

    /** 1=漢字, 2=記号, 0=なし */
    private static int readSeparator(String s, int[] pos, char kanji) {
        if (pos[0] >= s.length()) {
            return 0;
        }
        char c = s.charAt(pos[0]);
        if (c == kanji) {
            pos[0]++;
            return 1;
        }
        if (c == '.' || c == '/' || c == '-') {
            pos[0]++;
            return 2;
        }
        return 0;
    }

    private static HikariKitDateException parseError(String text) {
        return new HikariKitDateException(HikariKitDateException.Kind.PARSE, DateErrorCodes.WAREKI_UNREADABLE, "和暦として読めません");
    }

    private static HikariKitDateException invalid(String code, String message) {
        return new HikariKitDateException(HikariKitDateException.Kind.INVALID, code, message);
    }
}
