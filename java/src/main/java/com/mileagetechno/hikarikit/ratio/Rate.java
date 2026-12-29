package com.mileagetechno.hikarikit.ratio;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.divRoundNock;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pDigits;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pMode;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pow10;
import static com.mileagetechno.hikarikit.bizcore.Scaled.realign;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.colDec;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.decRatio;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.needFlag;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.sum;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** 割合・伸び率（ratio.rate.*）。 */
public final class Rate {
    private Rate() {
    }

    /** 単位 0 は百分率（×100）、1 は千分率（×1000）、2 は比（×1）。 */
    private static final long[] UNITS = {100, 1000, 1};

    private static boolean isDigits(String s, int from, int to) {
        for (int i = from; i < to; i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** 期の書き方（YYYY または YYYY-MM）→ {種類, 位置}。 */
    private static long[] seriesKey(String s) {
        if (s.length() == 4 && isDigits(s, 0, 4)) {
            long y = Long.parseLong(s);
            if (y < 1) {
                throw HikariKitError.range("0000 年は扱えません", RatioErrorCodes.YEAR_ZERO);
            }
            return new long[] {0, y};
        }
        if (s.length() == 7 && s.charAt(4) == '-' && isDigits(s, 0, 4) && isDigits(s, 5, 7)) {
            long y = Long.parseLong(s.substring(0, 4));
            long mo = Long.parseLong(s.substring(5));
            if (mo < 1 || mo > 12) {
                throw HikariKitError.invalidMsg("月が不正です", RatioErrorCodes.BAD_PERIOD_MONTH);
            }
            if (y < 1) {
                throw HikariKitError.range("0000 年は扱えません", RatioErrorCodes.YEAR_ZERO);
            }
            return new long[] {1, y * 12 + mo - 1};
        }
        throw HikariKitError.invalidMsg("期の書き方が不正です", RatioErrorCodes.BAD_PERIOD_TEXT);
    }

    /** 割合（numer ÷ denom × 単位）。unit 0 は %・1 は ‰・2 は比。denom が 0 なら null。 */
    public static String percent(String numer, String denom, int unit, int digits, int mode) {
        try {
            return implPercent(numer, denom, unit, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_PERCENT, new Object[] {numer, denom, unit, digits, mode});
        }
    }

    private static String implPercent(String numer, String denom, int unit, int digits, int mode) {
        Dec n = parseDec(numer);
        Dec dn = parseDec(denom);
        if (unit < 0 || unit > 2) {
            throw HikariKitError.invalidMsg("単位は 0〜2 です", ComErrorCodes.BAD_ENUM);
        }
        int d = pDigits(digits);
        int m = pMode(mode);
        if (dn.m.signum() == 0) {
            return null;
        }
        return fmtDec(decRatio(n.m, n.sc, dn.m, dn.sc, UNITS[unit], d, m), d);
    }

    /** 構成比（各値 ÷ 合計 × 100）。合計が 0 なら null。 */
    public static List<String> share(List<String> values, int digits, int mode) {
        try {
            return implShare(values, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SHARE, new Object[] {values, digits, mode});
        }
    }

    private static List<String> implShare(List<String> values, int digits, int mode) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        int m = pMode(mode);
        List<String> out = new ArrayList<String>();
        if (l.xs.isEmpty()) {
            return out;
        }
        BigInteger total = sum(l.xs);
        if (total.signum() == 0) {
            return null;
        }
        for (BigInteger x : l.xs) {
            out.add(fmtDec(decRatio(x, l.s, total, l.s, 100, d, m), d));
        }
        return out;
    }

    /** 構成比（合計がちょうど 100 になるように最大剰余法で配る）。値が負なら INVALID・合計が 0 なら null。 */
    public static List<String> shareFit(List<String> values, int digits) {
        try {
            return implShareFit(values, digits);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SHARE_FIT, new Object[] {values, digits});
        }
    }

    private static List<String> implShareFit(List<String> values, int digits) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        for (BigInteger x : l.xs) {
            if (x.signum() < 0) {
                throw HikariKitError.invalidMsg("値が負です", RatioErrorCodes.NEGATIVE_VALUE);
            }
        }
        List<String> out = new ArrayList<String>();
        if (l.xs.isEmpty()) {
            return out;
        }
        BigInteger total = sum(l.xs);
        if (total.signum() == 0) {
            return null;
        }
        BigInteger u = BigInteger.valueOf(100).multiply(pow10(d));
        final int n = l.xs.size();
        BigInteger[] fl = new BigInteger[n];
        final BigInteger[] rem = new BigInteger[n];
        BigInteger flSum = BigInteger.ZERO;
        for (int i = 0; i < n; i++) {
            BigInteger[] qr = l.xs.get(i).multiply(u).divideAndRemainder(total);
            fl[i] = qr[0];
            rem[i] = qr[1];
            flSum = flSum.add(qr[0]);
        }
        int left = u.subtract(flSum).intValue();
        List<Integer> order = new ArrayList<Integer>();
        for (int i = 0; i < n; i++) {
            order.add(i);
        }
        Collections.sort(order, new Comparator<Integer>() {
            @Override
            public int compare(Integer p, Integer q) {
                int c = rem[q].compareTo(rem[p]);
                return c != 0 ? c : Integer.compare(p, q);
            }
        });
        for (int k = 0; k < left; k++) { // left < n（各剰余は total 未満なので合計 < n）
            int i = order.get(k);
            fl[i] = fl[i].add(BigInteger.ONE);
        }
        for (int i = 0; i < n; i++) {
            out.add(fmtDec(fl[i], d));
        }
        return out;
    }

    /** 伸び率（(current − previous) ÷ |previous| × 100）。previous が 0 なら null。 */
    public static String growth(String current, String previous, int digits, int mode) {
        try {
            return implGrowth(current, previous, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_GROWTH, new Object[] {current, previous, digits, mode});
        }
    }

    private static String implGrowth(String current, String previous, int digits, int mode) {
        Dec c = parseDec(current);
        Dec p = parseDec(previous);
        int d = pDigits(digits);
        int m = pMode(mode);
        int s = Math.max(c.sc, p.sc);
        BigInteger cv = rescale(c.m, c.sc, s);
        BigInteger pv = rescale(p.m, p.sc, s);
        if (pv.signum() == 0) {
            return null;
        }
        return fmtDec(decRatio(cv.subtract(pv), s, pv.abs(), s, 100, d, m), d);
    }

    /** 達成率（実績 ÷ 目標 × 100）。cap（空でなければ）が上限（%）。目標が 0 なら null。上限は比べるだけ。 */
    public static String achievement(String actual, String target, String cap, int digits, int mode) {
        try {
            return implAchievement(actual, target, cap, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_ACHIEVEMENT, new Object[] {actual, target, cap, digits, mode});
        }
    }

    private static String implAchievement(String actual, String target, String cap, int digits, int mode) {
        Dec a = parseDec(actual);
        Dec t = parseDec(target);
        int d = pDigits(digits);
        int m = pMode(mode);
        BigInteger capv = null;
        if (!cap.isEmpty()) {
            Dec c = parseDec(cap);
            if (c.m.signum() < 0) {
                throw HikariKitError.invalidMsg("上限が負です", RatioErrorCodes.NEGATIVE_VALUE);
            }
            capv = divRoundNock(c.m, BigInteger.ONE, d - c.sc, m);   // 上限は 64 ビットに入らなくてよい（比べるだけ）
        }
        if (a.m.signum() < 0 || t.m.signum() < 0) {
            throw HikariKitError.invalidMsg("実績・目標が負です", RatioErrorCodes.NEGATIVE_VALUE);
        }
        if (t.m.signum() == 0) {
            return null;
        }
        BigInteger v = decRatio(a.m, a.sc, t.m, t.sc, 100, d, m);
        if (capv != null && v.compareTo(capv) > 0) {
            v = capv;
        }
        return fmtAns(v, d);
    }

    /** 寄与度（各項目の増減 ÷ 分母 × 100）。kind 0 は前期の合計、1 は増減の合計が分母。分母が 0 なら null。 */
    public static List<String> contribution(List<String> current, List<String> previous, int kind, int digits, int mode) {
        try {
            return implContribution(current, previous, kind, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_CONTRIBUTION, new Object[] {current, previous, kind, digits, mode});
        }
    }

    private static List<String> implContribution(List<String> current, List<String> previous, int kind, int digits, int mode) {
        DList c = parseDlist(current);
        DList p = parseDlist(previous);
        int k = needFlag(kind);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (c.xs.size() != p.xs.size()) {
            throw HikariKitError.invalidMsg("件数が違います", RatioErrorCodes.COUNT_MISMATCH);
        }
        List<String> out = new ArrayList<String>();
        if (c.xs.isEmpty()) {
            return out;
        }
        int s = Math.max(c.s, p.s);
        List<BigInteger> cs = realign(c.xs, c.s, s);
        List<BigInteger> ps = realign(p.xs, p.s, s);
        BigInteger cAll = sum(cs);
        BigInteger pAll = sum(ps);
        BigInteger den = k == 0 ? pAll : cAll.subtract(pAll);
        if (den.signum() == 0) {
            return null;
        }
        for (int i = 0; i < cs.size(); i++) {
            out.add(fmtDec(decRatio(cs.get(i).subtract(ps.get(i)), s, den, s, 100, d, m), d));
        }
        return out;
    }

    /**
     * 前年比・前月比。表 [期, 値] の各行に、lag 期前の値と比べた [期, 値, lag 期前の値, 比（%）, 伸び率（%）] を返す。
     * 期は YYYY か YYYY-MM（どちらかにそろえる）。比べる期が無ければ後ろ 3 つが空、lag 期前の値が 0 なら比と伸び率が空。
     */
    public static List<List<String>> seriesChange(List<List<String>> table, int lag, int digits, int mode) {
        try {
            return implSeriesChange(table, lag, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SERIES_CHANGE, new Object[] {table, lag, digits, mode});
        }
    }

    private static List<List<String>> implSeriesChange(List<List<String>> table, int lag, int digits, int mode) {
        List<List<String>> rows = needRows(table);
        if (lag < 1 || lag > 1200) {
            throw HikariKitError.invalidMsg("期数は 1〜1200 です", RatioErrorCodes.BAD_LAG);
        }
        int d = pDigits(digits);
        int m = pMode(mode);
        for (List<String> r : rows) {
            if (r.size() < 2) {
                throw HikariKitError.invalidMsg("行の列が足りません", RatioErrorCodes.ROW_TOO_SHORT);
            }
        }
        List<long[]> keys = new ArrayList<long[]>();
        for (List<String> r : rows) {
            keys.add(seriesKey(r.get(0)));
        }
        DList l = colDec(rows, 1);
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        Set<Long> kinds = new HashSet<Long>();
        for (long[] k : keys) {
            kinds.add(k[0]);
        }
        if (kinds.size() > 1) {
            throw HikariKitError.invalidMsg("期の書き方がそろっていません", RatioErrorCodes.PERIOD_STYLE_MIXED);
        }
        Map<Long, BigInteger> pos = new HashMap<Long, BigInteger>();
        for (int i = 0; i < rows.size(); i++) {
            Long idx = keys.get(i)[1];
            if (pos.containsKey(idx)) {
                throw HikariKitError.invalidMsg("同じ期が 2 回あります", RatioErrorCodes.DUPLICATE_PERIOD);
            }
            pos.put(idx, l.xs.get(i));
        }
        for (int i = 0; i < rows.size(); i++) {
            BigInteger x = l.xs.get(i);
            BigInteger base = pos.get(keys.get(i)[1] - lag);
            String name = rows.get(i).get(0);
            if (base == null) {
                out.add(new ArrayList<String>(Arrays.asList(name, fmtDec(x, l.s), "", "", "")));
            } else if (base.signum() == 0) {
                out.add(new ArrayList<String>(Arrays.asList(name, fmtDec(x, l.s), fmtDec(base, l.s), "", "")));
            } else {
                BigInteger ratio = decRatio(x, l.s, base, l.s, 100, d, m);
                BigInteger growth = decRatio(x.subtract(base), l.s, base.abs(), l.s, 100, d, m);
                out.add(new ArrayList<String>(Arrays.asList(name, fmtDec(x, l.s), fmtDec(base, l.s), fmtDec(ratio, d),
                        fmtDec(growth, d))));
            }
        }
        return out;
    }
}
