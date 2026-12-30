package com.mileagetechno.hikarikit.datescalendar;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MAX;
import static com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MIN;
import static com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT;
import static com.mileagetechno.hikarikit.datescalc.DateCore.MAX_ORD;
import static com.mileagetechno.hikarikit.datescalc.DateCore.MIN_ORD;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WD_KANJI;
import static com.mileagetechno.hikarikit.datescalc.DateCore.chk;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dateOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.digVal;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dim;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fmtDate;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.holidayName;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isDig;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isoWd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needMonth;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needYear;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ordOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.parseIso;
import static com.mileagetechno.hikarikit.datescalc.DateCore.rangeError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.toOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.zpad;

import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalc.HikariKitCalcException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.TreeSet;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 会社のカレンダー：文字で書いた定義（{@code base=std;weekly=wed;dates=…}）から営業日を数える・探す・動かす／
 * 営業時間で期限を求める（関数 id {@code dates.calendar.*}）。最後の引数 {@code calendar} が定義の文字列。
 *
 * <p>定義の書き方・誤りの場所つきの INVALID（{@link HikariKitCalendarException#getWhere()}）は 説明書_日付の拡充モジュール.md。
 * 祝日を使う定義（{@code holiday=jp}・{@code base} が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
 * 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
 * 同じ定義を何度も読み直さないよう、読んだ定義は小さな入れ物に取っておく（スレッドから呼んでも安全）。
 */
public final class CompanyCalendar {
    private CompanyCalendar() {
    }

    /** adjust の寄せ方: そのまま */
    public static final int ADJUST_NONE = 0;
    /** adjust の寄せ方: 翌営業日 */
    public static final int ADJUST_NEXT = 1;
    /** adjust の寄せ方: 前営業日 */
    public static final int ADJUST_PREV = 2;
    /** adjust の寄せ方: 翌営業日（月をまたぐなら前営業日） */
    public static final int ADJUST_NEXT_OR_PREV = 3;
    /** adjust の寄せ方: 前営業日（月をまたぐなら翌営業日） */
    public static final int ADJUST_PREV_OR_NEXT = 4;

    private static final String WS = " \t\r\n　";
    private static final String[] CAL_WD = {"mon", "tue", "wed", "thu", "fri", "sat", "sun"};
    private static final String[] CAL_NAMES = {"base", "weekly", "nth", "yearly", "holiday", "dates", "work"};
    private static final String[] CAL_BASES = {"none", "std", "bank", "gov"};
    private static final String[] NTH_HEADS = {"1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"};

    // ---------------------------------------------------------------- 定義
    /** 読み込んだカレンダーの定義（読んだあとは変えない） */
    public static final class Cal {
        String base = "none";
        boolean[] weekly = new boolean[8]; // 添字は ISO の曜日
        int[][] nth = new int[0][]; // {n, 曜日}
        int[][] yearly = new int[0][]; // {月*100+日, 月*100+日}
        String holiday = "none";
        long[][] dates = new long[0][]; // {通日, 通日}
        long[][] work = new long[0][];
        String text = "";
        boolean usesHoliday;
    }

    private static HikariKitCalendarException invalidAt(String where, String code) {
        String msg = "カレンダーの定義が不正です" + (where != null && !where.isEmpty() ? "（" + where + "）" : "");
        return new HikariKitCalendarException(code, msg, where);
    }

    /** 場所なしの INVALID（営業時間・日時・列挙の番号の誤りなど。文面は呼ぶ側が決める） */
    private static HikariKitCalendarException invalidAtMsg(String message, String code) {
        return new HikariKitCalendarException(code, message, null);
    }

    /** Python の str.split(sep) と同じ（区切りは文字どおり。空の要素も残す） */
    private static List<String> splitLit(String s, String sep) {
        List<String> out = new ArrayList<String>();
        int from = 0;
        while (true) {
            int i = s.indexOf(sep, from);
            if (i < 0) {
                out.add(s.substring(from));
                return out;
            }
            out.add(s.substring(from, i));
            from = i + sep.length();
        }
    }

    private static List<String> items(String value) {
        return value.isEmpty() ? new ArrayList<String>() : splitLit(value, ",");
    }

    private static int indexOf(String[] a, String s) {
        for (int i = 0; i < a.length; i++) {
            if (a[i].equals(s)) {
                return i;
            }
        }
        return -1;
    }

    /** {@code MM-DD} → 月*100+日 */
    private static int parseMd(String t, String name, int idx) {
        if (t.length() != 5 || t.charAt(2) != '-' || !isDig(t.substring(0, 2)) || !isDig(t.substring(3))) {
            throw invalidAt(name + ":" + idx, DatesCalendarErrorCodes.BAD_YEARLY_ITEM);
        }
        int m = digVal(t.substring(0, 2));
        int d = digVal(t.substring(3));
        if (m < 1 || m > 12 || d < 1 || d > dim(2000, m)) { // 2/29 は書いてよい（うるう年だけ休み）
            throw invalidAt(name + ":" + idx, DatesCalendarErrorCodes.BAD_YEARLY_ITEM);
        }
        return m * 100 + d;
    }

    private static long[] parseDateItem(String t, String name, int idx) {
        List<String> parts = splitLit(t, "..");
        if (parts.size() > 2) {
            throw invalidAt(name + ":" + idx, DatesCalendarErrorCodes.BAD_DATE_ITEM);
        }
        long a;
        long b;
        try {
            a = parseIso(parts.get(0));
            b = parts.size() == 1 ? a : parseIso(parts.get(1));
        } catch (HikariKitCalcException e) {
            throw invalidAt(name + ":" + idx, DatesCalendarErrorCodes.BAD_DATE_ITEM);
        }
        if (a > b) {
            throw invalidAt(name + ":" + idx, DatesCalendarErrorCodes.BAD_DATE_ITEM);
        }
        return new long[] {a, b};
    }

    private static String fmtMd(int md) {
        return zpad(md / 100, 2) + "-" + zpad(md % 100, 2);
    }

    private static long[][] sortedRanges(TreeSet<Long> keys) {
        long[][] r = new long[keys.size()][];
        int i = 0;
        for (long k : keys) {
            r[i++] = new long[] {k >> 22, k & ((1L << 22) - 1)};
        }
        return r;
    }

    private static String joinRanges(long[][] v) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < v.length; i++) {
            if (i > 0) {
                sb.append(',');
            }
            sb.append(fmtDate((int) v[i][0]));
            if (v[i][0] != v[i][1]) {
                sb.append("..").append(fmtDate((int) v[i][1]));
            }
        }
        return sb.toString();
    }

    /**
     * カレンダーの定義を読む。決め: 空の区切り（末尾の {@code ;} など）は無視。{@code 名前} だけで {@code =} が無いものは
     * INVALID@名前。値が空の {@code weekly=} などの並びは「なし」、{@code base=}・{@code holiday=} は INVALID@名前。
     */
    private static Cal parseCalendarUncached(String text) {
        Cal cal = new Cal();
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < text.length(); i++) {
            if (WS.indexOf(text.charAt(i)) < 0) {
                sb.append(text.charAt(i));
            }
        }
        String s = sb.toString();
        List<String> seen = new ArrayList<String>();
        for (String seg : splitLit(s, ";")) {
            if (seg.isEmpty()) {
                continue;
            }
            int eqAt = seg.indexOf('=');
            String name = eqAt < 0 ? seg : seg.substring(0, eqAt);
            String value = eqAt < 0 ? "" : seg.substring(eqAt + 1);
            if (indexOf(CAL_NAMES, name) < 0) {
                throw invalidAt(name, DatesCalendarErrorCodes.UNKNOWN_OR_DUPLICATE_NAME);
            }
            if (seen.contains(name)) {
                throw invalidAt(name, DatesCalendarErrorCodes.UNKNOWN_OR_DUPLICATE_NAME);
            }
            seen.add(name);
            if (eqAt < 0) {
                throw invalidAt(name, DatesCalendarErrorCodes.MISSING_EQUALS);
            }
            if (name.equals("base")) {
                if (indexOf(CAL_BASES, value) < 0) {
                    throw invalidAt(name, DatesCalendarErrorCodes.BAD_BASE_OR_HOLIDAY);
                }
                cal.base = value;
            } else if (name.equals("holiday")) {
                if (!value.equals("jp") && !value.equals("none")) {
                    throw invalidAt(name, DatesCalendarErrorCodes.BAD_BASE_OR_HOLIDAY);
                }
                cal.holiday = value;
            } else if (name.equals("weekly")) {
                int i = 0;
                for (String t : items(value)) {
                    i++;
                    int w = indexOf(CAL_WD, t);
                    if (w < 0) {
                        throw invalidAt("weekly:" + i, DatesCalendarErrorCodes.BAD_WEEKLY_OR_NTH);
                    }
                    cal.weekly[w + 1] = true;
                }
            } else if (name.equals("nth")) {
                TreeSet<Integer> got = new TreeSet<Integer>(); // 曜日*100 + (n+5) の順
                int i = 0;
                for (String t : items(value)) {
                    i++;
                    String w = t.length() >= 3 ? t.substring(t.length() - 3) : t;
                    String head = t.length() >= 3 ? t.substring(0, t.length() - 3) : "";
                    int wi = indexOf(CAL_WD, w);
                    if (wi < 0 || indexOf(NTH_HEADS, head) < 0) {
                        throw invalidAt("nth:" + i, DatesCalendarErrorCodes.BAD_WEEKLY_OR_NTH);
                    }
                    got.add((wi + 1) * 100 + Integer.parseInt(head) + 5);
                }
                cal.nth = new int[got.size()][];
                int k = 0;
                for (int key : got) {
                    cal.nth[k++] = new int[] {key % 100 - 5, key / 100};
                }
            } else if (name.equals("yearly")) {
                TreeSet<Integer> got = new TreeSet<Integer>(); // (始め, 終わり) の順
                int i = 0;
                for (String t : items(value)) {
                    i++;
                    List<String> parts = splitLit(t, "..");
                    if (parts.size() > 2) {
                        throw invalidAt("yearly:" + i, DatesCalendarErrorCodes.BAD_YEARLY_ITEM);
                    }
                    int a = parseMd(parts.get(0), "yearly", i);
                    int b = parts.size() == 1 ? a : parseMd(parts.get(1), "yearly", i);
                    got.add(a * 10000 + b);
                }
                cal.yearly = new int[got.size()][];
                int k = 0;
                for (int key : got) {
                    cal.yearly[k++] = new int[] {key / 10000, key % 10000};
                }
            } else { // dates / work
                TreeSet<Long> got = new TreeSet<Long>();
                int i = 0;
                for (String t : items(value)) {
                    i++;
                    long[] r = parseDateItem(t, name, i);
                    got.add((r[0] << 22) | r[1]);
                }
                if (name.equals("dates")) {
                    cal.dates = sortedRanges(got);
                } else {
                    cal.work = sortedRanges(got);
                }
            }
        }
        cal.usesHoliday = !cal.base.equals("none") || cal.holiday.equals("jp");
        // 決まった形
        List<String> parts = new ArrayList<String>();
        if (seen.contains("base")) {
            parts.add("base=" + cal.base);
        }
        StringBuilder w = new StringBuilder();
        for (int i = 1; i <= 7; i++) {
            if (cal.weekly[i]) {
                w.append(w.length() > 0 ? "," : "").append(CAL_WD[i - 1]);
            }
        }
        if (w.length() > 0) {
            parts.add("weekly=" + w);
        }
        if (cal.nth.length > 0) {
            StringBuilder n = new StringBuilder();
            for (int i = 0; i < cal.nth.length; i++) {
                n.append(i > 0 ? "," : "").append(cal.nth[i][0]).append(CAL_WD[cal.nth[i][1] - 1]);
            }
            parts.add("nth=" + n);
        }
        if (cal.yearly.length > 0) {
            StringBuilder y = new StringBuilder();
            for (int i = 0; i < cal.yearly.length; i++) {
                int a = cal.yearly[i][0];
                int b = cal.yearly[i][1];
                y.append(i > 0 ? "," : "").append(fmtMd(a));
                if (a != b) {
                    y.append("..").append(fmtMd(b));
                }
            }
            parts.add("yearly=" + y);
        }
        if (seen.contains("holiday")) {
            parts.add("holiday=" + cal.holiday);
        }
        if (cal.dates.length > 0) {
            parts.add("dates=" + joinRanges(cal.dates));
        }
        if (cal.work.length > 0) {
            parts.add("work=" + joinRanges(cal.work));
        }
        cal.text = String.join(";", parts);
        return cal;
    }

    private static final ConcurrentHashMap<String, Cal> CACHE = new ConcurrentHashMap<String, Cal>();

    /** 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。 */
    public static Cal parseCalendar(String text) {
        Cal cal = CACHE.get(text);
        if (cal == null) {
            cal = parseCalendarUncached(text);
            if (CACHE.size() >= 256) {
                CACHE.clear();
            }
            CACHE.put(text, cal);
        }
        return cal;
    }

    // ---------------------------------------------------------------- 休みの判定
    private static boolean inRanges(long n, long[][] rs) {
        for (long[] r : rs) {
            if (r[0] <= n && n <= r[1]) {
                return true;
            }
        }
        return false;
    }

    private static String closedReason(Cal cal, int n) {
        if (inRanges(n, cal.work)) {
            return null; // 決め: work に当たれば祝日の範囲も見ずに営業日
        }
        int[] v = fromOrd(n);
        int y = v[0];
        int m = v[1];
        int d = v[2];
        if (cal.usesHoliday && (y < HOL_MIN || y > HOL_MAX)) {
            throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        int w = isoWd(n);
        if (!cal.base.equals("none")) {
            if (w == 6) {
                return "土曜";
            }
            if (w == 7) {
                return "日曜";
            }
        }
        if (cal.usesHoliday) {
            String h = holidayName(n);
            if (h != null) {
                return h;
            }
        }
        if (cal.base.equals("bank") && ((m == 12 && d == 31) || (m == 1 && d <= 3))) {
            return "年末年始";
        }
        if (cal.base.equals("gov") && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) {
            return "年末年始";
        }
        if (cal.weekly[w]) {
            return "毎週";
        }
        if (cal.nth.length > 0) {
            int k = (d - 1) / 7 + 1;
            int back = (dim(y, m) - d) / 7 + 1;
            for (int[] nw : cal.nth) {
                int nn = nw[0];
                if (nw[1] == w && (k == nn || back == -nn)) {
                    String wk = WD_KANJI.substring(w - 1, w);
                    if (nn > 0) {
                        return "第" + nn + wk + "曜";
                    }
                    if (nn == -1) {
                        return "最終" + wk + "曜";
                    }
                    return "後ろから第" + (-nn) + wk + "曜";
                }
            }
        }
        int md = m * 100 + d;
        for (int[] r : cal.yearly) {
            int a = r[0];
            int b = r[1];
            if (a <= b ? (a <= md && md <= b) : (md >= a || md <= b)) {
                return "毎年";
            }
        }
        if (inRanges(n, cal.dates)) {
            return "指定日";
        }
        return null;
    }

    public static boolean isBd(Cal cal, int n) {
        return closedReason(cal, n) == null;
    }

    /** n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE */
    public static int step(Cal cal, int n, int direction) {
        int c = n;
        for (int i = 0; i < LIST_LIMIT; i++) {
            c += direction;
            if (c < MIN_ORD || c > MAX_ORD) {
                throw rangeError();
            }
            if (isBd(cal, c)) {
                return c;
            }
        }
        throw rangeError("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NO_BUSINESS_DAY_IN_LIMIT);
    }

    private static int addBusinessDaysOrd(int n, int k, String text) {
        Cal cal = parseCalendar(text);
        int s = k >= 0 ? 1 : -1;
        long cnt = Math.abs((long) k);
        for (long i = 0; i < cnt; i++) {
            n = step(cal, n, s);
        }
        return n;
    }

    private static int adjustOrd(int n, int mode, String text) {
        if (mode < 0 || mode > 4) {
            throw invalidAtMsg("寄せ方の番号が不正です", ComErrorCodes.BAD_ENUM); // 列挙の番号の誤りは、定義の誤りより先
        }
        Cal cal = parseCalendar(text);
        if (mode == 0 || isBd(cal, n)) {
            return n;
        }
        if (mode == 1) {
            return step(cal, n, 1);
        }
        if (mode == 2) {
            return step(cal, n, -1);
        }
        int[] ym = Arrays.copyOf(fromOrd(n), 2);
        if (mode == 3) {
            int f = step(cal, n, 1);
            int[] fv = fromOrd(f);
            return (fv[0] == ym[0] && fv[1] == ym[1]) ? f : step(cal, n, -1);
        }
        int p = step(cal, n, -1);
        int[] pv = fromOrd(p);
        return (pv[0] == ym[0] && pv[1] == ym[1]) ? p : step(cal, n, 1);
    }

    public static int nthBd(Cal cal, int y, int m, int k) {
        if (k == 0) {
            throw invalidAtMsg("何番目かに 0 は渡せません", DateErrorCodes.BAD_NTH_OR_MONTH);
        }
        needMonth(m);
        needYear(y);
        int first = toOrd(y, m, 1);
        int dm = dim(y, m);
        long target = Math.abs((long) k);
        int c = 0;
        for (int i = 0; i < dm; i++) {
            int n = k < 0 ? first + dm - 1 - i : first + i;
            if (isBd(cal, n)) {
                c++;
                if (c == target) {
                    return n;
                }
            }
        }
        throw invalidAtMsg("その月に指定した番目の営業日がありません", DateErrorCodes.NOT_ENOUGH_BUSINESS_DAYS);
    }

    // ---------------------------------------------------------------- 営業時間
    /** 営業時間の定義 {@code 09:00-12:00,13:00-18:00} → {{開始の分, 終了の分}, ...}。誤りは INVALID。 */
    public static int[][] parseHours(String text) {
        if (text.isEmpty()) {
            throw invalidAtMsg("営業時間が空です", DatesCalendarErrorCodes.BAD_HOURS);
        }
        List<int[]> out = new ArrayList<int[]>();
        for (String part : splitLit(text, ",")) {
            if (part.length() != 11 || part.charAt(5) != '-') {
                throw invalidAtMsg("営業時間の形が不正です", DatesCalendarErrorCodes.BAD_HOURS);
            }
            int a = hm(part.substring(0, 5), false, DatesCalendarErrorCodes.BAD_HOURS);
            int b = hm(part.substring(6), true, DatesCalendarErrorCodes.BAD_HOURS);
            if (a >= b || (!out.isEmpty() && a < out.get(out.size() - 1)[1])) {
                throw invalidAtMsg("営業時間の順序か重なりが不正です", DatesCalendarErrorCodes.BAD_HOURS);
            }
            out.add(new int[] {a, b});
        }
        return out.toArray(new int[0][]);
    }

    public static int hm(String t, boolean allow24, String code) {
        if (t.length() != 5 || t.charAt(2) != ':' || !isDig(t.substring(0, 2)) || !isDig(t.substring(3))) {
            throw invalidAtMsg("HH:MM の形ではありません", code);
        }
        int h = digVal(t.substring(0, 2));
        int mi = digVal(t.substring(3));
        if (mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))) {
            throw invalidAtMsg("時刻が不正です", code);
        }
        return h * 60 + mi;
    }

    /** {@code YYYY-MM-DD HH:MM} → {通日, 0 時からの分}。形の誤りは INVALID */
    public static int[] parseDt(String s) {
        // Python の len・添字は文字（コードポイント）単位。サロゲートペアを含む文字列も同じ数え方にする
        if (s.codePointCount(0, s.length()) != 16) {
            throw invalidAtMsg("YYYY-MM-DD HH:MM の形ではありません", DatesCalendarErrorCodes.BAD_DATETIME);
        }
        int d10 = s.offsetByCodePoints(0, 10);
        if (s.length() == d10 || s.charAt(d10) != ' ') {
            throw invalidAtMsg("YYYY-MM-DD HH:MM の形ではありません", DatesCalendarErrorCodes.BAD_DATETIME);
        }
        int n = parseIso(s.substring(0, d10));
        int t = hm(s.substring(d10 + 1), false, DatesCalendarErrorCodes.BAD_DATETIME);
        return new int[] {n, t};
    }

    public static String fmtDt(int n, int hm) {
        if (hm >= 1440) {
            n = chk((long) n + 1);
            hm -= 1440;
        }
        return fmtDate(n) + " " + zpad(hm / 60, 2) + ":" + zpad(hm % 60, 2);
    }

    // ---------------------------------------------------------------- 公開 API
    /** 定義を検査して決まった形に並べ直す。誤りは {@link HikariKitCalendarException}（getWhere に場所）。 */
    public static String normalize(String calendar) {
        try {
            return implNormalize(calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NORMALIZE, new Object[] {calendar});
        }
    }

    private static String implNormalize(String calendar) {
        return parseCalendar(calendar).text;
    }

    /** 営業日か。 */
    public static boolean isBusinessDay(LocalDate date, String calendar) {
        try {
            return implIsBusinessDay(date, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_IS_BUSINESS_DAY, new Object[] {date, calendar});
        }
    }

    private static boolean implIsBusinessDay(LocalDate date, String calendar) {
        int n = ordOf(date);
        return isBd(parseCalendar(calendar), n);
    }

    /** 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null。 */
    public static String closedReason(LocalDate date, String calendar) {
        try {
            return implClosedReason(date, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_CLOSED_REASON, new Object[] {date, calendar});
        }
    }

    private static String implClosedReason(LocalDate date, String calendar) {
        int n = ordOf(date);
        return closedReason(parseCalendar(calendar), n);
    }

    /** 翌営業日。 */
    public static LocalDate nextBusinessDay(LocalDate date, String calendar) {
        try {
            return implNextBusinessDay(date, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NEXT_BUSINESS_DAY, new Object[] {date, calendar});
        }
    }

    private static LocalDate implNextBusinessDay(LocalDate date, String calendar) {
        int n = ordOf(date);
        return dateOf(step(parseCalendar(calendar), n, 1));
    }

    /** 前営業日。 */
    public static LocalDate prevBusinessDay(LocalDate date, String calendar) {
        try {
            return implPrevBusinessDay(date, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_PREV_BUSINESS_DAY, new Object[] {date, calendar});
        }
    }

    private static LocalDate implPrevBusinessDay(LocalDate date, String calendar) {
        int n = ordOf(date);
        return dateOf(step(parseCalendar(calendar), n, -1));
    }

    /** n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。 */
    public static LocalDate addBusinessDays(LocalDate date, int n, String calendar) {
        try {
            return implAddBusinessDays(date, n, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_DAYS, new Object[] {date, n, calendar});
        }
    }

    private static LocalDate implAddBusinessDays(LocalDate date, int n, String calendar) {
        int o = ordOf(date);
        return dateOf(addBusinessDaysOrd(o, n, calendar));
    }

    /** 営業日に寄せる（mode は ADJUST_*）。 */
    public static LocalDate adjust(LocalDate date, int mode, String calendar) {
        try {
            return implAdjust(date, mode, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADJUST, new Object[] {date, mode, calendar});
        }
    }

    private static LocalDate implAdjust(LocalDate date, int mode, String calendar) {
        int o = ordOf(date);
        return dateOf(adjustOrd(o, mode, calendar));
    }

    /** 両端を含む営業日数。from が後なら負。 */
    public static int countBusinessDays(LocalDate from, LocalDate to, String calendar) {
        try {
            return implCountBusinessDays(from, to, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_COUNT_BUSINESS_DAYS, new Object[] {from, to, calendar});
        }
    }

    private static int implCountBusinessDays(LocalDate from, LocalDate to, String calendar) {
        int a = ordOf(from);
        int b = ordOf(to);
        Cal cal = parseCalendar(calendar);
        int sign = 1;
        if (a > b) {
            int t = a;
            a = b;
            b = t;
            sign = -1;
        }
        int c = 0;
        for (int n = a; n <= b; n++) {
            if (isBd(cal, n)) {
                c++;
            }
        }
        return c * sign;
    }

    /** 営業日の一覧。3,700 個を超えると RANGE。 */
    public static List<LocalDate> listBusinessDays(LocalDate from, LocalDate to, String calendar) {
        try {
            return implListBusinessDays(from, to, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_BUSINESS_DAYS, new Object[] {from, to, calendar});
        }
    }

    private static List<LocalDate> implListBusinessDays(LocalDate from, LocalDate to, String calendar) {
        int a = ordOf(from);
        int b = ordOf(to);
        Cal cal = parseCalendar(calendar);
        List<LocalDate> out = new ArrayList<LocalDate>();
        for (int n = a; n <= b; n++) {
            if (isBd(cal, n)) {
                out.add(dateOf(n));
                if (out.size() > LIST_LIMIT) {
                    throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG);
                }
            }
        }
        return out;
    }

    /** 休みの日と理由の表 {@code [[YYYY-MM-DD, 理由], ...]}。3,700 行を超えると RANGE。 */
    public static List<List<String>> listClosedDays(LocalDate from, LocalDate to, String calendar) {
        try {
            return implListClosedDays(from, to, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_CLOSED_DAYS, new Object[] {from, to, calendar});
        }
    }

    private static List<List<String>> implListClosedDays(LocalDate from, LocalDate to, String calendar) {
        int a = ordOf(from);
        int b = ordOf(to);
        Cal cal = parseCalendar(calendar);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int n = a; n <= b; n++) {
            String r = closedReason(cal, n);
            if (r != null) {
                out.add(Arrays.asList(fmtDate(n), r));
                if (out.size() > LIST_LIMIT) {
                    throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG);
                }
            }
        }
        return out;
    }

    /** 月の営業日数。 */
    public static int businessDaysInMonth(int year, int month, String calendar) {
        try {
            return implBusinessDaysInMonth(year, month, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, new Object[] {year, month, calendar});
        }
    }

    private static int implBusinessDaysInMonth(int year, int month, String calendar) {
        Cal cal = parseCalendar(calendar);
        needMonth(month);
        needYear(year);
        int first = toOrd(year, month, 1);
        int dm = dim(year, month);
        int c = 0;
        for (int i = 0; i < dm; i++) {
            if (isBd(cal, first + i)) {
                c++;
            }
        }
        return c;
    }

    /** 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。 */
    public static LocalDate nthBusinessDay(int year, int month, int n, String calendar) {
        try {
            return implNthBusinessDay(year, month, n, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NTH_BUSINESS_DAY, new Object[] {year, month, n, calendar});
        }
    }

    private static LocalDate implNthBusinessDay(int year, int month, int n, String calendar) {
        Cal cal = parseCalendar(calendar);
        return dateOf(nthBd(cal, year, month, n));
    }

    /** 月の最後の営業日。 */
    public static LocalDate lastBusinessDay(int year, int month, String calendar) {
        try {
            return implLastBusinessDay(year, month, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LAST_BUSINESS_DAY, new Object[] {year, month, calendar});
        }
    }

    private static LocalDate implLastBusinessDay(int year, int month, String calendar) {
        Cal cal = parseCalendar(calendar);
        return dateOf(nthBd(cal, year, month, -1));
    }

    /**
     * 営業時間だけを数えて minutes 分後の日時（{@code YYYY-MM-DD HH:MM}）。hours は {@code 09:00-12:00,13:00-18:00} の形。
     * 日時は文字列で受け渡す（秒なし・24 時間表記）。返す日付が 9999-12-31 を超えるなら RANGE。
     */
    public static String addBusinessMinutes(String datetime, int minutes, String hours, String calendar) {
        try {
            return implAddBusinessMinutes(datetime, minutes, hours, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_MINUTES, new Object[] {datetime, minutes, hours, calendar});
        }
    }

    private static String implAddBusinessMinutes(String datetime, int minutes, String hours, String calendar) {
        int[] dt = parseDt(datetime);
        if (minutes < 0) {
            throw invalidAtMsg("分は 0 以上です", DatesCalendarErrorCodes.NEGATIVE_MINUTES);
        }
        int[][] periods = parseHours(hours);
        Cal cal = parseCalendar(calendar);
        int day = dt[0];
        int t = dt[1];
        if (!isBd(cal, day)) {
            day = step(cal, day, 1);
            t = 0;
        }
        long remaining = minutes;
        while (true) {
            for (int[] p : periods) {
                if (p[1] <= t) {
                    continue; // もう終わった時間帯
                }
                int start = Math.max(p[0], t);
                if (remaining <= p[1] - start) {
                    return fmtDt(day, (int) (start + remaining));
                }
                remaining -= p[1] - start;
            }
            day = step(cal, day, 1);
            t = 0;
        }
    }

    /** 2 つの日時の間の営業時間（分）。from が後なら負。 */
    public static long businessMinutesBetween(String fromDatetime, String toDatetime, String hours, String calendar) {
        try {
            return implBusinessMinutesBetween(fromDatetime, toDatetime, hours, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, new Object[] {fromDatetime, toDatetime, hours, calendar});
        }
    }

    private static long implBusinessMinutesBetween(String fromDatetime, String toDatetime, String hours, String calendar) {
        int[] a = parseDt(fromDatetime);
        int[] b = parseDt(toDatetime);
        int[][] periods = parseHours(hours);
        Cal cal = parseCalendar(calendar);
        int sign = 1;
        if (a[0] > b[0] || (a[0] == b[0] && a[1] > b[1])) {
            int[] t = a;
            a = b;
            b = t;
            sign = -1;
        }
        long total = 0;
        for (int n = a[0]; n <= b[0]; n++) {
            if (!isBd(cal, n)) {
                continue;
            }
            int lo = n == a[0] ? a[1] : 0;
            int hi = n == b[0] ? b[1] : 1440;
            for (int[] p : periods) {
                total += Math.max(0, Math.min(p[1], hi) - Math.max(p[0], lo));
            }
        }
        return total * sign;
    }
}
