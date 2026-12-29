package com.mileagetechno.hikarikit.datesterms;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.LIST_LIMIT;

import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Spec;
import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal;
import com.mileagetechno.hikarikit.datescalendar.DatesCalendarErrorCodes;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;

/** 繰り返しの予定（関数 id {@code dates.terms.recur_next}）。 */
public final class Recur {
    private Recur() {
    }

    private static final String[] REC_COMMON = {"type", "include", "adjust"};
    private static final String[] WD = {"mon", "tue", "wed", "thu", "fri", "sat", "sun"};
    private static final int REC_SCAN_LIMIT = 200000;
    /** 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか */
    private static final int REC_BACK = 62;
    /** カレンダーを引く回数の上限（1 回の呼び出しで。超えたら RANGE） */
    private static final int REC_BD_BUDGET = 300000;

    private static final Map<String, String[]> REC_KEYS = new LinkedHashMap<String, String[]>();
    private static final Map<String, Integer> REC_INTERVAL_MAX = new LinkedHashMap<String, Integer>();

    static {
        REC_KEYS.put("daily", new String[] {"interval"});
        REC_KEYS.put("weekly", new String[] {"interval", "weekday"});
        REC_KEYS.put("monthly_day", new String[] {"interval", "day", "short"});
        REC_KEYS.put("monthly_end", new String[] {"interval"});
        REC_KEYS.put("monthly_nth", new String[] {"interval", "nth", "weekday"});
        REC_KEYS.put("monthly_bd", new String[] {"interval", "nth"});
        REC_KEYS.put("yearly", new String[] {"interval", "month", "day", "short"});
        REC_INTERVAL_MAX.put("daily", 3700);
        REC_INTERVAL_MAX.put("weekly", 520);
        REC_INTERVAL_MAX.put("monthly_day", 120);
        REC_INTERVAL_MAX.put("monthly_end", 120);
        REC_INTERVAL_MAX.put("monthly_nth", 120);
        REC_INTERVAL_MAX.put("monthly_bd", 120);
        REC_INTERVAL_MAX.put("yearly", 100);
    }

    /** 読み込んだ規則 */
    private static final class Rule {
        String type;
        int interval;
        int include;
        int adjust;
        boolean clip = true;
        int[] weekdays = new int[0];
        int weekday;
        int day;
        int nth;
        int month;
    }

    private static boolean contains(String[] a, String s) {
        for (String x : a) {
            if (x.equals(s)) {
                return true;
            }
        }
        return false;
    }

    private static int wdIndex(String s) {
        for (int i = 0; i < WD.length; i++) {
            if (WD[i].equals(s)) {
                return i;
            }
        }
        return -1;
    }

    /** Python の str.split(",") と同じ（空の要素も残す） */
    private static List<String> splitComma(String s) {
        List<String> out = new ArrayList<String>();
        int start = 0;
        while (true) {
            int k = s.indexOf(',', start);
            if (k < 0) {
                out.add(s.substring(start));
                return out;
            }
            out.add(s.substring(start, k));
            start = k + 1;
        }
    }

    private static Rule parseRule(String rule) {
        TreeSet<String> allowed = new TreeSet<String>(Arrays.asList(REC_COMMON));
        for (String[] ks : REC_KEYS.values()) {
            allowed.addAll(Arrays.asList(ks));
        }
        Map<String, String> spec = Spec.parse(rule, allowed, new ArrayList<String>(), "spec");
        String typ = spec.get("type");
        if (typ == null || !REC_KEYS.containsKey(typ)) {
            throw HikariKitError.invalid("type", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
        }
        String[] keys = REC_KEYS.get(typ);
        for (String k : spec.keySet()) {
            if (!contains(REC_COMMON, k) && !contains(keys, k)) {
                throw HikariKitError.invalid(k, "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED);
            }
        }
        Rule r = new Rule();
        r.type = typ;
        r.interval = (int) Spec.specInt(spec, "interval", 1L, (long) REC_INTERVAL_MAX.get(typ), 1L);
        r.include = (int) Spec.specInt(spec, "include", 0L, 1L, 0L);
        r.adjust = (int) Spec.specInt(spec, "adjust", 0L, 4L, 0L);
        if (contains(keys, "short")) {
            String sh = spec.containsKey("short") ? spec.get("short") : "clip";
            if (!sh.equals("clip") && !sh.equals("skip")) {
                throw HikariKitError.invalid("short", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
            r.clip = sh.equals("clip");
        }
        if (typ.equals("weekly")) {
            if (!spec.containsKey("weekday")) {
                throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
            TreeSet<Integer> set = new TreeSet<Integer>();
            for (String t : splitComma(spec.get("weekday"))) {
                int idx = wdIndex(t);
                if (idx < 0) {
                    throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
                }
                set.add(idx + 1);
            }
            r.weekdays = new int[set.size()];
            int q = 0;
            for (Integer w : set) {
                r.weekdays[q++] = w.intValue();
            }
        }
        if (typ.equals("monthly_day")) {
            r.day = (int) Spec.specInt(spec, "day", 1L, 31L);
        }
        if (typ.equals("monthly_nth")) {
            long nth = Spec.specInt(spec, "nth", -5L, 5L);
            if (nth == 0) {
                throw HikariKitError.invalid("nth", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
            r.nth = (int) nth;
            String wd = spec.get("weekday");
            int idx = wd == null ? -1 : wdIndex(wd);
            if (idx < 0) {
                throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
            r.weekday = idx + 1;
        }
        if (typ.equals("monthly_bd")) {
            long nth = Spec.specInt(spec, "nth", -23L, 23L);
            if (nth == 0) {
                throw HikariKitError.invalid("nth", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
            r.nth = (int) nth;
        }
        if (typ.equals("yearly")) {
            r.month = (int) Spec.specInt(spec, "month", 1L, 12L);
            r.day = (int) Spec.specInt(spec, "day", 1L, 31L);
            if (r.day > DateCore.dim(2000, r.month)) {
                throw HikariKitError.invalid("day", "不正な値です", DatesTermsErrorCodes.BAD_RULE);
            }
        }
        return r;
    }

    /** カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本と同じ順で数える）。 */
    private static final class Budget {
        private final Cal cal;
        private int count;

        Budget(Cal cal) {
            this.cal = cal;
        }

        boolean bd(int d) {
            count++;
            if (count > REC_BD_BUDGET) {
                throw HikariKitError.range("カレンダーを調べる回数が多すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE);
            }
            return TermsUtil.isBd(cal, d);
        }

        int step(int d, int direction) {
            int c = d;
            for (int i = 0; i < DateCore.LIST_LIMIT; i++) {
                c += direction;
                if (c < DateCore.MIN_ORD || c > DateCore.MAX_ORD) {
                    throw HikariKitError.range("範囲の外です", DateErrorCodes.DATE_OUT_OF_RANGE);
                }
                if (bd(c)) {
                    return c;
                }
            }
            throw HikariKitError.range("範囲の外です", DatesCalendarErrorCodes.NO_BUSINESS_DAY_IN_LIMIT);
        }

        int adjust(int d, int mode) {
            if (mode == 0 || bd(d)) {
                return d;
            }
            if (mode == 1) {
                return step(d, 1);
            }
            if (mode == 2) {
                return step(d, -1);
            }
            int[] ym = DateCore.fromOrd(d);
            if (mode == 3) {
                int f = step(d, 1);
                int[] fv = DateCore.fromOrd(f);
                return (fv[0] == ym[0] && fv[1] == ym[1]) ? f : step(d, -1);
            }
            int p = step(d, -1);
            int[] pv = DateCore.fromOrd(p);
            return (pv[0] == ym[0] && pv[1] == ym[1]) ? p : step(d, 1);
        }

        /** 月の k 番目の営業日（負なら月末から）。その月に無ければ -1（手本では INVALID を受けて「その月は無し」にする）。 */
        int nthBd(int y, int m, int k) {
            DateCore.needMonth(m);
            DateCore.needYear(y);
            int first = DateCore.toOrd(y, m, 1);
            int dm = DateCore.dim(y, m);
            int target = Math.abs(k);
            int c = 0;
            for (int i = 0; i < dm; i++) {
                int d = k < 0 ? first + dm - 1 - i : first + i;
                if (bd(d)) {
                    c++;
                    if (c == target) {
                        return d;
                    }
                }
            }
            return -1;
        }
    }

    /** anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す入れ物（手本のジェネレーターと同じ順・同じ回数で調べる）。 */
    private static final class Candidates {
        private final Rule r;
        private final int anchor;
        private final int lo;
        private final Budget cal;
        private final int itv;
        private final long[] buf = new long[8];
        private int bufLen;
        private int bufPos;
        private boolean done;
        private int scans;
        private long k;
        private long idx0;
        private int ay;

        Candidates(Rule r, int anchor, int lo, Budget cal) {
            this.r = r;
            this.anchor = anchor;
            this.lo = lo;
            this.cal = cal;
            this.itv = r.interval;
            String typ = r.type;
            if (typ.equals("daily")) {
                k = Math.max(0L, -Math.floorDiv((long) anchor - lo, (long) itv));
            } else if (typ.equals("weekly")) {
                long w0 = (long) anchor - (DateCore.isoWd(anchor) - 1);
                k = Math.max(0L, Math.floorDiv(lo - w0, 7L * itv));
            } else {
                int[] av = DateCore.fromOrd(anchor);
                ay = av[0];
                if (typ.equals("yearly")) {
                    k = Math.max(0L, Math.floorDiv((long) DateCore.fromOrd(lo)[0] - ay, (long) itv));
                } else {
                    idx0 = (long) ay * 12 + av[1] - 1;
                    int[] lv = DateCore.fromOrd(lo);
                    k = Math.max(0L, Math.floorDiv((long) lv[0] * 12 + lv[1] - 1 - idx0, (long) itv));
                }
            }
        }

        /** 次の候補（通日）。もう無ければ -1。 */
        long next() {
            while (bufPos >= bufLen) {
                if (done) {
                    return -1;
                }
                bufPos = 0;
                bufLen = 0;
                fill();
            }
            return buf[bufPos++];
        }

        private void put(long c) {
            buf[bufLen++] = c;
        }

        /** 外側の 1 回分を作る（0 個以上の候補を入れ物に入れる。尽きたら done） */
        private void fill() {
            String typ = r.type;
            if (typ.equals("daily")) {
                long c = anchor + k * itv;
                if (c > DateCore.MAX_ORD) {
                    done = true;
                    return;
                }
                put(c);
                k++;
                return;
            }
            if (typ.equals("weekly")) {
                long w0 = (long) anchor - (DateCore.isoWd(anchor) - 1);
                long base = w0 + k * 7L * itv;
                if (base > DateCore.MAX_ORD) {
                    done = true;
                    return;
                }
                for (int wd : r.weekdays) {
                    long c = base + wd - 1;
                    if (c >= anchor && c >= lo) {
                        if (c > DateCore.MAX_ORD) {
                            done = true;
                            return;
                        }
                        put(c);
                    }
                }
                k++;
                return;
            }
            if (typ.equals("yearly")) {
                long y = ay + k * itv;
                if (y > 9999) {
                    done = true;
                    return;
                }
                scans++;
                if (scans > REC_SCAN_LIMIT) {
                    throw HikariKitError.range("探す範囲が広すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE);
                }
                int mo = r.month;
                int d = r.day;
                long c = -1;
                if (d <= DateCore.dim(y, mo)) {
                    c = DateCore.toOrdL(y, mo, d);
                } else if (r.clip) {
                    c = DateCore.toOrdL(y, mo, DateCore.dim(y, mo));
                }
                if (c >= 0 && c >= anchor && c >= lo) {
                    put(c);
                }
                k++;
                return;
            }
            long t = idx0 + k * itv;
            long y = Math.floorDiv(t, 12L);
            int m = (int) Math.floorMod(t, 12L) + 1;
            if (y > 9999) {
                done = true;
                return;
            }
            scans++;
            if (scans > REC_SCAN_LIMIT) {
                throw HikariKitError.range("探す範囲が広すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE);
            }
            int yi = (int) y;
            int dm = DateCore.dim(yi, m);
            long c = -1;
            if (typ.equals("monthly_day")) {
                if (r.day <= dm) {
                    c = DateCore.toOrd(yi, m, r.day);
                } else if (r.clip) {
                    c = DateCore.toOrd(yi, m, dm);
                }
            } else if (typ.equals("monthly_end")) {
                c = DateCore.toOrd(yi, m, dm);
            } else if (typ.equals("monthly_nth")) {
                int nth = r.nth;
                int wd = r.weekday;
                int day;
                if (nth > 0) {
                    int first = DateCore.toOrd(yi, m, 1);
                    day = 1 + Math.floorMod(wd - DateCore.isoWd(first), 7) + (nth - 1) * 7;
                } else {
                    int last = DateCore.toOrd(yi, m, dm);
                    day = dm - Math.floorMod(DateCore.isoWd(last) - wd, 7) - (-nth - 1) * 7;
                }
                if (day >= 1 && day <= dm) {
                    c = DateCore.toOrd(yi, m, day);
                }
            } else {
                c = cal.nthBd(yi, m, r.nth);
            }
            if (c >= 0 && c >= anchor && c >= lo) {
                put(c);
            }
            k++;
        }
    }

    /**
     * 規則 rule（{@code type=monthly_nth;nth=2;weekday=tue} など）の予定を、起点 anchor から数えて fromDate より後
     * （{@code include=1} ならその日も）の n 件（1〜3700）返す。休みの日の寄せ方は規則の {@code adjust}。
     * 9999-12-31 までに n 件なければ RANGE。
     */
    public static List<LocalDate> recurNext(String rule, LocalDate anchor, LocalDate fromDate, int n, String calendar) {
        try {
            return implRecurNext(rule, anchor, fromDate, n, calendar);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_RECUR_NEXT, new Object[] {rule, anchor, fromDate, n, calendar});
        }
    }

    private static List<LocalDate> implRecurNext(String rule, LocalDate anchor, LocalDate fromDate, int n, String calendar) {
        Rule r = parseRule(rule);
        if (n < 1) {
            throw HikariKitError.invalidMsg("個数は 1 以上です", DatesTermsErrorCodes.BAD_COUNT);
        }
        if (n > LIST_LIMIT) {
            throw HikariKitError.range("個数は 3700 までです", BizcoreErrorCodes.TOO_MANY_ITEMS);
        }
        Budget cal = new Budget(TermsUtil.parseCalendar(calendar));
        int a = DateCore.ordOf(anchor);
        int f = DateCore.ordOf(fromDate);
        int lo = Math.max(a, f + (r.include != 0 ? 0 : 1));
        int rawLo = Math.max(a, lo - REC_BACK);
        List<LocalDate> out = new ArrayList<LocalDate>();
        int last = 0;
        Candidates it = new Candidates(r, a, rawLo, cal);
        while (true) {
            long c = it.next();
            if (c < 0) {
                break;
            }
            int adj = cal.adjust((int) c, r.adjust);
            if (adj <= last) {
                continue;
            }
            last = adj;
            if (adj >= lo) {
                out.add(DateCore.dateOf(adj));
                if (out.size() == n) {
                    return out;
                }
            }
        }
        throw HikariKitError.range("予定が 9999-12-31 までに足りません", DateErrorCodes.DATE_OUT_OF_RANGE);
    }
}
