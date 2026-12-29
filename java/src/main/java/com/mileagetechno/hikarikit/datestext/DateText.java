package com.mileagetechno.hikarikit.datestext;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MAX_ORD;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MIN_ORD;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dateOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dim;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.invalid;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isDig;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isoWd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ordOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.parseError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.rangeError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.toOrdL;
import static com.mileagetechno.hikarikit.datescalc.DateCore.zpad;

import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalc.DateCore.EraRow;
import java.time.LocalDate;

/**
 * 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする
 * （関数 id {@code dates.text.*}）。
 *
 * <p>読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
 * 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は docs/dates-ext.md。
 * 全角の英数・記号（U+FF01〜U+FF5E）だけ半角にし、Unicode の正規化（NFKC）は使わない。
 */
public final class DateText {
    private DateText() {
    }

    /** format_range の書式: 2026年4月1日〜2027年3月31日 */
    public static final int RANGE_SEIREKI = 0;
    /** format_range の書式: 2026年4月1日〜30日（同じ年・月を省く） */
    public static final int RANGE_SEIREKI_SHORT = 1;
    /** format_range の書式: 令和8年4月1日〜令和9年3月31日 */
    public static final int RANGE_WAREKI = 2;
    /** format_range の書式: 令和の年・月を省く形 */
    public static final int RANGE_WAREKI_SHORT = 3;
    /** format_year_month の書式: 2026年12月 */
    public static final int YM_SEIREKI = 0;
    /** format_year_month の書式: 令和8年12月 */
    public static final int YM_WAREKI = 1;
    /** format_year_month の書式: R8.12 */
    public static final int YM_ABBR = 2;
    /** format_year_month の書式: R08.12 */
    public static final int YM_ABBR_ZERO = 3;

    private static final String WS = " \t\r\n　";
    private static final String KPOS = "〇一二三四五六七八九";
    private static final String KALL = KPOS + "十百千";

    // ---------------------------------------------------------------- 読み取りの部品
    /** 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。 */
    private static String norm(String text) {
        StringBuilder sb = new StringBuilder(text.length());
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (c >= 0xFF01 && c <= 0xFF5E) {
                c = (char) (c - 0xFEE0);
            }
            sb.append(c);
        }
        return sb.toString();
    }

    private static boolean isWs(char c) {
        return WS.indexOf(c) >= 0;
    }

    private static String stripWs(String s) {
        int i = 0;
        int j = s.length();
        while (i < j && isWs(s.charAt(i))) {
            i++;
        }
        while (j > i && isWs(s.charAt(j - 1))) {
            j--;
        }
        return s.substring(i, j);
    }

    private static char asciiLower(char c) {
        return (c >= 'A' && c <= 'Z') ? (char) (c + 32) : c;
    }

    private static boolean eqIgnoreAsciiCase(String a, String b) {
        if (a.length() != b.length()) {
            return false;
        }
        for (int i = 0; i < a.length(); i++) {
            if (asciiLower(a.charAt(i)) != asciiLower(b.charAt(i))) {
                return false;
            }
        }
        return true;
    }

    /** 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0 */
    private static int weekdayToken(String tok) {
        if (tok.length() == 1 && DateCore.WD_KANJI.indexOf(tok.charAt(0)) >= 0) {
            return DateCore.WD_KANJI.indexOf(tok.charAt(0)) + 1;
        }
        if (tok.length() == 3 && DateCore.WD_KANJI.indexOf(tok.charAt(0)) >= 0 && tok.substring(1).equals("曜日")) {
            return DateCore.WD_KANJI.indexOf(tok.charAt(0)) + 1;
        }
        for (int i = 0; i < 7; i++) {
            if (eqIgnoreAsciiCase(tok, DateCore.WD_EN3[i]) || eqIgnoreAsciiCase(tok, DateCore.WD_EN[i])) {
                return i + 1;
            }
        }
        return 0;
    }

    private static boolean isDigit(char c) {
        return c >= '0' && c <= '9';
    }

    /** 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（{@code 20 26}）に空白があれば PARSE。 */
    private static String squeezeWs(String s) {
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (isWs(c)) {
                // 呼ぶ側が先頭・末尾の空白を取ってあるので、空白の前後には必ず文字がある
                char a = s.charAt(i - 1);
                int j = i + 1;
                while (isWs(s.charAt(j))) {
                    j++;
                }
                boolean aNum = isDigit(a) || KALL.indexOf(a) >= 0;
                boolean bNum = isDigit(s.charAt(j)) || KALL.indexOf(s.charAt(j)) >= 0;
                if (aNum && bNum) {
                    throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
                }
                continue;
            }
            out.append(c);
        }
        return out.toString();
    }

    /** 末尾の曜日を取り除く結果（残り・ISO の曜日。無ければ 0）。 */
    private static final class WdSplit {
        final String rest;
        final int wd;

        WdSplit(String rest, int wd) {
            this.rest = rest;
            this.wd = wd;
        }
    }

    /**
     * 末尾の曜日を取り除く。決め: {@code (月)} {@code (月曜日)} {@code (Mon)} {@code (Monday)} のかっこつきと、
     * かっこなしの {@code 月曜日} だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
     */
    private static WdSplit stripWeekday(String s) {
        if (s.endsWith(")")) {
            int i = s.lastIndexOf('(');
            if (i >= 0) {
                int w = weekdayToken(s.substring(i + 1, s.length() - 1));
                if (w != 0) {
                    return new WdSplit(stripWs(s.substring(0, i)), w);
                }
            }
        }
        if (s.length() >= 3 && s.endsWith("曜日") && DateCore.WD_KANJI.indexOf(s.charAt(s.length() - 3)) >= 0) {
            return new WdSplit(stripWs(s.substring(0, s.length() - 3)),
                    DateCore.WD_KANJI.indexOf(s.charAt(s.length() - 3)) + 1);
        }
        return new WdSplit(s, 0);
    }

    /** 読んだ数。kind 'a' 半角（form = 桁数）・'k' 漢数字（pos: 〇 の並べ書き、place: 位取り）。 */
    private static final class Num {
        char kind;
        long value;
        /** 'a' は桁数、'k' の並べ書きは文字数 */
        int digits;
        /** 'k' の形: true なら位取り */
        boolean place;
        /** 位取りで千があるか */
        boolean hasSen;
        int next;
    }

    private static final long VALUE_CAP = 1000000000000L;

    private static Num kanjiValue(String tok) {
        Num r = new Num();
        r.kind = 'k';
        boolean allPos = true;
        for (int i = 0; i < tok.length(); i++) {
            if (KPOS.indexOf(tok.charAt(i)) < 0) {
                allPos = false;
                break;
            }
        }
        if (allPos) {
            long v = 0;
            for (int i = 0; i < tok.length(); i++) {
                v = Math.min(v * 10 + KPOS.indexOf(tok.charAt(i)), VALUE_CAP);
            }
            r.value = v;
            r.place = false;
            r.digits = tok.length();
            return r;
        }
        int pos = 0;
        long total = 0;
        boolean hasSen = false;
        String[] units = {"千", "百", "十"};
        int[] mults = {1000, 100, 10};
        for (int u = 0; u < 3; u++) {
            if (pos + 1 < tok.length() && "一二三四五六七八九".indexOf(tok.charAt(pos)) >= 0
                    && tok.substring(pos + 1, pos + 2).equals(units[u])) {
                total += KPOS.indexOf(tok.charAt(pos)) * mults[u];
                pos += 2;
                hasSen = hasSen || u == 0;
            } else if (pos < tok.length() && tok.substring(pos, pos + 1).equals(units[u])) {
                total += mults[u];
                pos += 1;
                hasSen = hasSen || u == 0;
            }
        }
        if (pos < tok.length() && "一二三四五六七八九".indexOf(tok.charAt(pos)) >= 0) {
            total += KPOS.indexOf(tok.charAt(pos));
            pos++;
        }
        if (pos != tok.length()) {
            return null;
        }
        r.value = total;
        r.place = true;
        r.hasSen = hasSen;
        return r;
    }

    /** 数を読む。数でなければ null。漢数字の文法違反は PARSE。 */
    private static Num readNum(String s, int i) {
        if (i >= s.length()) {
            return null;
        }
        char c = s.charAt(i);
        if (isDigit(c)) {
            int j = i;
            while (j < s.length() && isDigit(s.charAt(j))) {
                j++;
            }
            Num r = new Num();
            r.kind = 'a';
            r.value = DateCore.digVal(s.substring(i, j));
            r.digits = j - i;
            r.next = j;
            return r;
        }
        if (KALL.indexOf(c) >= 0) {
            int j = i;
            while (j < s.length() && KALL.indexOf(s.charAt(j)) >= 0) {
                j++;
            }
            Num r = kanjiValue(s.substring(i, j));
            if (r == null) {
                throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
            }
            r.next = j;
            return r;
        }
        return null;
    }

    /** 元号の書き出しの結果（元号 or null・読んだ長さ）。 */
    private static final class EraPrefix {
        final EraRow era;
        final int len;

        EraPrefix(EraRow era, int len) {
            this.era = era;
            this.len = len;
        }
    }

    private static EraPrefix readEraPrefix(String s) {
        for (EraRow e : DateCore.ERAS) {
            if (s.startsWith(e.name)) {
                return new EraPrefix(e, 2);
            }
        }
        for (EraRow e : DateCore.ERAS) {
            if (s.startsWith(e.one)) {
                return new EraPrefix(e, 1);
            }
        }
        char c = s.charAt(0); // 呼ぶ側が空でないことを確かめてある
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')) {
            String up = String.valueOf(Character.toUpperCase(c));
            for (EraRow e : DateCore.ERAS) {
                if (up.equals(e.abbr)) {
                    return new EraPrefix(e, 1);
                }
            }
        }
        return new EraPrefix(null, 0);
    }

    /** 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE） */
    private static boolean gregYearOk(Num t) {
        if (t.kind == 'a') {
            return t.digits == 4;
        }
        return (!t.place && t.digits == 4) || (t.place && t.hasSen);
    }

    /** 日付・年月の書き方を読んだ結果（意味の検査はまだ）。 */
    private static final class Scan {
        EraRow era;
        long yv;
        int mv;
        int dv;
    }

    private static Scan scan(String s, boolean withDay) {
        Scan r = new Scan();
        if (withDay && s.length() == 8 && isDig(s)) {
            r.yv = Integer.parseInt(s.substring(0, 4));
            r.mv = Integer.parseInt(s.substring(4, 6));
            r.dv = Integer.parseInt(s.substring(6));
            return r;
        }
        if (!withDay && s.length() == 6 && isDig(s)) {
            r.yv = Integer.parseInt(s.substring(0, 4));
            r.mv = Integer.parseInt(s.substring(4));
            return r;
        }
        EraPrefix ep = readEraPrefix(s);
        EraRow era = ep.era;
        int i = ep.len;
        boolean gan = false;
        char ykind;
        long yv;
        if (era != null) {
            if (s.startsWith("元", i)) {
                gan = true;
                yv = 1;
                ykind = 'g';
                i += 1;
            } else {
                Num t = readNum(s, i);
                if (t == null) {
                    throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
                }
                if (t.kind == 'a' && t.digits > 3) {
                    throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
                }
                ykind = t.kind;
                yv = t.value;
                i = t.next;
            }
        } else {
            Num t = readNum(s, i);
            if (t == null || !gregYearOk(t)) {
                throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
            }
            ykind = t.kind;
            yv = t.value;
            i = t.next;
        }
        if (i >= s.length()) {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        char sep = s.charAt(i);
        boolean marker;
        if (sep == '年') {
            marker = true;
        } else if ((sep == '.' || sep == '/' || sep == '-') && !gan && ykind == 'a') {
            marker = false; // 記号の区切りは半角の数だけ
        } else {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        i++;
        Num t = readNum(s, i);
        if (t == null || (t.kind == 'a' && t.digits > 2) || (!marker && t.kind != 'a')) {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        int mv = (int) Math.min(t.value, Integer.MAX_VALUE);
        i = t.next;
        int dv = 0;
        if (marker) {
            if (!s.startsWith("月", i)) {
                throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
            }
            i++;
            if (withDay) {
                t = readNum(s, i);
                if (t == null || (t.kind == 'a' && t.digits > 2)) {
                    throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
                }
                dv = (int) Math.min(t.value, Integer.MAX_VALUE);
                i = t.next;
                if (!s.startsWith("日", i)) {
                    throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
                }
                i++;
            }
        } else if (withDay) {
            if (!s.startsWith(String.valueOf(sep), i)) {
                throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
            }
            t = readNum(s, i + 1);
            if (t == null || t.kind != 'a' || t.digits > 2) {
                throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
            }
            dv = (int) t.value;
            i = t.next;
        }
        if (i != s.length()) {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        r.era = era;
        r.yv = yv;
        r.mv = mv;
        r.dv = dv;
        return r;
    }

    private static int resolveDate(EraRow era, long yv, int m, int d) {
        if (era == null) {
            if (m < 1 || m > 12 || d < 1 || d > dim(yv, m)) {
                throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE);
            }
            if (yv < 1 || yv > 9999) {
                throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE);
            }
            return (int) toOrdL(yv, m, d);
        }
        if (yv < 1) {
            throw invalid("和暦の年は 1 以上です", DateErrorCodes.BAD_ERA_YEAR);
        }
        long gy = fromOrd(era.first)[0] + yv - 1;
        if (m < 1 || m > 12 || d < 1 || d > dim(gy, m)) {
            throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE);
        }
        long n = toOrdL(gy, m, d);
        if (n < WAREKI_MIN_ORD) {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        if (n < era.first || (era.hasLast() && n > era.last)) {
            throw invalid("その元号の期間にない日です", DateErrorCodes.OUTSIDE_ERA);
        }
        if (n > WAREKI_MAX_ORD) {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        return (int) n;
    }

    private static int parseDateOrd(String text) {
        String s = stripWs(norm(text));
        WdSplit sp = stripWeekday(s);
        s = sp.rest;
        if (s.isEmpty()) {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        s = squeezeWs(s);
        Scan sc = scan(s, true);
        int n = resolveDate(sc.era, sc.yv, sc.mv, sc.dv);
        if (sp.wd != 0 && isoWd(n) != sp.wd) {
            throw invalid("曜日が日付と合いません", DatesTextErrorCodes.WEEKDAY_MISMATCH); // 曜日が日付と合わない
        }
        return n;
    }

    private static String fmtEraYear(int ey) {
        return ey == 1 ? "元" : String.valueOf(ey);
    }

    private static final String[] TOKENS = {"yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee",
        "m", "d", "g", "e", "E"};

    private static String formatDateOrd(int n, String pattern) {
        int[] v = fromOrd(n);
        int y = v[0];
        int m = v[1];
        int d = v[2];
        int wd = isoWd(n) - 1;
        StringBuilder out = new StringBuilder();
        int i = 0;
        while (i < pattern.length()) {
            char c = pattern.charAt(i);
            if (c == '"') {
                int j = pattern.indexOf('"', i + 1);
                if (j < 0) {
                    throw invalid("引用符が閉じていません", DatesTextErrorCodes.UNCLOSED_QUOTE); // 決め: 閉じていない引用符は INVALID
                }
                out.append(pattern, i + 1, j);
                i = j + 1;
                continue;
            }
            String tok = null;
            for (String t : TOKENS) {
                if (pattern.startsWith(t, i)) {
                    tok = t;
                    break;
                }
            }
            if (tok == null) {
                out.append(c);
                i++;
                continue;
            }
            i += tok.length();
            if (tok.equals("yyyy")) {
                out.append(zpad(y, 4));
            } else if (tok.equals("yy")) {
                out.append(zpad(y % 100, 2));
            } else if (tok.equals("m")) {
                out.append(m);
            } else if (tok.equals("mm")) {
                out.append(zpad(m, 2));
            } else if (tok.equals("d")) {
                out.append(d);
            } else if (tok.equals("dd")) {
                out.append(zpad(d, 2));
            } else if (tok.equals("dddd")) {
                out.append(DateCore.WD_EN[wd]);
            } else if (tok.equals("ddd")) {
                out.append(DateCore.WD_EN3[wd]);
            } else if (tok.equals("aaaa")) {
                out.append(DateCore.WD_KANJI.charAt(wd)).append("曜日");
            } else if (tok.equals("aaa")) {
                out.append(DateCore.WD_KANJI.charAt(wd));
            } else {
                EraRow e = DateCore.eraOfOrd(n);
                int ey = DateCore.eraYear(n, e);
                if (tok.equals("ggg")) {
                    out.append(e.name);
                } else if (tok.equals("gg")) {
                    out.append(e.one);
                } else if (tok.equals("g")) {
                    out.append(e.abbr);
                } else if (tok.equals("e")) {
                    out.append(ey);
                } else if (tok.equals("ee")) {
                    out.append(zpad(ey, 2));
                } else {
                    out.append(fmtEraYear(ey));
                }
            }
        }
        return out.toString();
    }

    private static String formatRangeOrd(int a, int b, int style) {
        if (style < 0 || style > 3) {
            throw invalid("書式の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        if (a > b) {
            throw invalid("終了日が開始日より前です", DatesCalcErrorCodes.END_BEFORE_START);
        }
        if (style == 0 || style == 1) {
            int[] av = fromOrd(a);
            int[] bv = fromOrd(b);
            String left = av[0] + "年" + av[1] + "月" + av[2] + "日";
            if (style == 1 && a == b) {
                return left; // 同じ日なら日付 1 つだけ
            }
            String right;
            if (style == 0 || av[0] != bv[0]) {
                right = bv[0] + "年" + bv[1] + "月" + bv[2] + "日";
            } else if (av[1] != bv[1]) {
                right = bv[1] + "月" + bv[2] + "日";
            } else {
                right = bv[2] + "日";
            }
            return left + "〜" + right;
        }
        EraRow ea = DateCore.eraOfOrd(a);
        int eya = DateCore.eraYear(a, ea);
        EraRow eb = DateCore.eraOfOrd(b);
        int eyb = DateCore.eraYear(b, eb);
        int[] av = fromOrd(a);
        int[] bv = fromOrd(b);
        String left = ea.name + fmtEraYear(eya) + "年" + av[1] + "月" + av[2] + "日";
        if (style == 3 && a == b) {
            return left;
        }
        String right;
        if (style == 2 || ea != eb || eya != eyb) {
            right = eb.name + fmtEraYear(eyb) + "年" + bv[1] + "月" + bv[2] + "日";
        } else if (av[1] != bv[1]) {
            right = bv[1] + "月" + bv[2] + "日";
        } else {
            right = bv[2] + "日";
        }
        return left + "〜" + right;
    }

    private static String parseYearMonthText(String text) {
        String s = stripWs(norm(text));
        s = squeezeWs(s);
        if (s.length() > 1 && (s.charAt(s.length() - 1) == '分' || s.charAt(s.length() - 1) == '度')) {
            s = s.substring(0, s.length() - 1); // 決め: 「分」「度」はどの書き方の後ろにもつけてよい
        }
        if (s.isEmpty()) {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE);
        }
        Scan sc = scan(s, false);
        int m = sc.mv;
        long yv = sc.yv;
        if (m < 1 || m > 12) {
            throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH);
        }
        if (sc.era == null) {
            if (yv < 1 || yv > 9999) {
                throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE);
            }
            return DateCore.fmtYm((int) yv, m);
        }
        if (yv < 1) {
            throw invalid("和暦の年は 1 以上です", DateErrorCodes.BAD_ERA_YEAR);
        }
        long gy = fromOrd(sc.era.first)[0] + yv - 1;
        long first = toOrdL(gy, m, 1);
        long last = toOrdL(gy, m, dim(gy, m));
        if (last < WAREKI_MIN_ORD) {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        if (last < sc.era.first || (sc.era.hasLast() && first > sc.era.last)) {
            throw invalid("その元号の期間にない月です", DateErrorCodes.OUTSIDE_ERA); // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
        }
        if (first > WAREKI_MAX_ORD) {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        return DateCore.fmtYm((int) gy, m);
    }

    private static String formatYearMonthText(String ym, int style) {
        int[] v = DateCore.parseYm(ym);
        int y = v[0];
        int m = v[1];
        if (style == 0) {
            return y + "年" + m + "月";
        }
        if (style < 1 || style > 3) {
            throw invalid("書式の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        int last = (int) toOrdL(y, m, dim(y, m)); // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
        EraRow e = DateCore.eraOfOrd(last);
        int ey = DateCore.eraYear(last, e);
        if (style == 1) {
            return e.name + fmtEraYear(ey) + "年" + m + "月";
        }
        if (style == 2) {
            return e.abbr + ey + "." + m;
        }
        return e.abbr + zpad(ey, 2) + "." + zpad(m, 2);
    }

    // ---------------------------------------------------------------- 公開 API
    /** 西暦・和暦・漢数字・曜日つきの日付を読んで {@link LocalDate} にする。 */
    public static LocalDate parseDate(String text) {
        try {
            return implParseDate(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_PARSE_DATE, new Object[] {text});
        }
    }

    private static LocalDate implParseDate(String text) {
        return dateOf(parseDateOrd(text));
    }

    /** Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。 */
    public static String formatDate(LocalDate date, String pattern) {
        try {
            return implFormatDate(date, pattern);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_DATE, new Object[] {date, pattern});
        }
    }

    private static String implFormatDate(LocalDate date, String pattern) {
        return formatDateOrd(ordOf(date), pattern);
    }

    /** 期間を文字にする。from が後なら INVALID。 */
    public static String formatRange(LocalDate from, LocalDate to, int style) {
        try {
            return implFormatRange(from, to, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_RANGE, new Object[] {from, to, style});
        }
    }

    private static String implFormatRange(LocalDate from, LocalDate to, int style) {
        int a = ordOf(from);
        int b = ordOf(to);
        return formatRangeOrd(a, b, style);
    }

    /** 年月を読んで {@code YYYY-MM} にする。 */
    public static String parseYearMonth(String text) {
        try {
            return implParseYearMonth(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_PARSE_YEAR_MONTH, new Object[] {text});
        }
    }

    private static String implParseYearMonth(String text) {
        return parseYearMonthText(text);
    }

    /** {@code YYYY-MM} を文字にする（元号をまたぐ月は月末の日の元号）。 */
    public static String formatYearMonth(String ym, int style) {
        try {
            return implFormatYearMonth(ym, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_YEAR_MONTH, new Object[] {ym, style});
        }
    }

    private static String implFormatYearMonth(String ym, int style) {
        return formatYearMonthText(ym, style);
    }
}
