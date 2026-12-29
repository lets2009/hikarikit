package com.mileagetechno.hikarikit.stats;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.ck;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pDigits;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pMode;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pow10;
import static com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv;
import static com.mileagetechno.hikarikit.bizcore.Scaled.sqrtRatioRound;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 基本の統計（stats.basic.*）。値の一覧は小数の文字列のリスト（空のリストは 0 件）。
 * 小数は文字列（{@code 12.345} の形）で受け渡し、浮動小数点を使わない。仕様は docs/analytics.md・docs/analytics-design.md。
 */
public final class Stats {
    private Stats() {
    }

    private static final BigInteger TWO = BigInteger.valueOf(2);

    private static BigInteger big(long v) {
        return BigInteger.valueOf(v);
    }

    private static Map<BigInteger, Integer> modeCounts(List<BigInteger> xs) {
        Map<BigInteger, Integer> cnt = new HashMap<BigInteger, Integer>();
        for (BigInteger x : xs) {
            Integer c = cnt.get(x);
            cnt.put(x, c == null ? 1 : c + 1);
        }
        return cnt;
    }

    /** 分子と分母（有理数）。 */
    private static final class Rat {
        final BigInteger num;
        final BigInteger den;

        Rat(BigInteger num, BigInteger den) {
            this.num = num;
            this.den = den;
        }
    }

    /** 昇順の ys（整数）の k 番目（1 始まり。範囲の外は端の値）。 */
    private static BigInteger xAt(List<BigInteger> ys, long k) {
        int n = ys.size();
        if (k < 1) {
            return ys.get(0);
        }
        if (k > n) {
            return ys.get(n - 1);
        }
        return ys.get((int) (k - 1));
    }

    /**
     * 昇順の ys（整数）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman &amp; Fan (1996)。
     * 途中の積（値 × 分母）は 64 ビットを超えてよい。
     */
    private static Rat quantileRat(List<BigInteger> ys, long a, long b, int method) {
        long n = ys.size();
        if (method == 1) {
            long j = Math.floorDiv(n * a + b - 1, b);
            return new Rat(xAt(ys, j), BigInteger.ONE);
        }
        if (method == 2) {
            long na = n * a;
            if (Math.floorMod(na, b) == 0) {
                long j = Math.floorDiv(na, b);
                return new Rat(xAt(ys, j).add(xAt(ys, j + 1)), TWO);
            }
            return new Rat(xAt(ys, Math.floorDiv(na + b - 1, b)), BigInteger.ONE);
        }
        if (method == 3) {
            long h = 2 * n * a - b;
            long d2 = 2 * b;
            long j = Math.floorDiv(h, d2);
            long r = Math.floorMod(h, d2);
            boolean gamma0 = r == 0 && Math.floorMod(j, 2L) == 0;
            return new Rat(gamma0 ? xAt(ys, j) : xAt(ys, j + 1), BigInteger.ONE);
        }
        long na = n * a;
        long h;
        long dn;
        if (method == 4) {
            h = na;
            dn = b;
        } else if (method == 5) {
            h = 2 * na + b;
            dn = 2 * b;
        } else if (method == 6) {
            h = (n + 1) * a;
            dn = b;
        } else if (method == 7) {
            h = (n - 1) * a + b;
            dn = b;
        } else if (method == 8) {
            h = (3 * n + 1) * a + b;
            dn = 3 * b;
        } else {
            h = (8 * n + 2) * a + 3 * b;
            dn = 8 * b;
        }
        long j = Math.floorDiv(h, dn);
        long r = Math.floorMod(h, dn);
        return new Rat(xAt(ys, j).multiply(big(dn - r)).add(xAt(ys, j + 1).multiply(big(r))), big(dn));
    }

    /** 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ {分子, 分母}。 */
    private static long[] parseP(String p) {
        Dec d = parseDec(p);
        if (d.sc > 4 || d.m.signum() < 0 || d.m.compareTo(BigInteger.TEN.pow(d.sc)) > 0) {
            throw HikariKitError.invalidMsg("位置は 0〜1（小数点以下 4 桁まで）です", StatsErrorCodes.BAD_QUANTILE_POSITION);
        }
        return new long[] {d.m.longValue(), BigInteger.TEN.pow(d.sc).longValue()};
    }

    private static int needMethod(int method) {
        if (method < 1 || method > 9) {
            throw HikariKitError.invalidMsg("方法は 1〜9 です", ComErrorCodes.BAD_ENUM);
        }
        return method;
    }

    private static int needFlag(int v) {
        if (v < 0 || v > 1) {
            throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        return v;
    }

    private static BigInteger total(List<BigInteger> xs) {
        BigInteger t = BigInteger.ZERO;
        for (BigInteger x : xs) {
            t = t.add(x);
        }
        return t;
    }

    /**
     * n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
     * 最大で n=10^5・|x−x0|&lt;2×10^15 のとき約 4×10^40（136 ビット）。
     */
    private static BigInteger ss(List<BigInteger> xs) {
        int n = xs.size();
        BigInteger t = BigInteger.ZERO;
        BigInteger q = BigInteger.ZERO;
        for (BigInteger x : xs) {
            BigInteger r = x.subtract(xs.get(0));
            t = t.add(r);
            q = q.add(r.multiply(r));
        }
        return big(n).multiply(q).subtract(t.multiply(t));
    }

    private static BigInteger varDen(long n, int kind) {
        return kind == 0 ? big(n * n) : big(n * (n - 1));
    }

    private static List<BigInteger> sorted(List<BigInteger> xs) {
        List<BigInteger> ys = new ArrayList<BigInteger>(xs);
        Collections.sort(ys);
        return ys;
    }

    /** 件数。 */
    public static long count(List<String> values) {
        try {
            return implCount(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_COUNT, new Object[] {values});
        }
    }

    private static long implCount(List<String> values) {
        return parseDlist(values).xs.size();
    }

    /** 合計（答えが 64 ビットを超えたら RANGE）。 */
    public static String sum(List<String> values) {
        try {
            return implSum(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_SUM, new Object[] {values});
        }
    }

    private static String implSum(List<String> values) {
        DList l = parseDlist(values);
        return fmtAns(total(l.xs), l.s);
    }

    /** 最小値。値が無ければ null。 */
    public static String min(List<String> values) {
        try {
            return implMin(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MIN, new Object[] {values});
        }
    }

    private static String implMin(List<String> values) {
        DList l = parseDlist(values);
        if (l.xs.isEmpty()) {
            return null;
        }
        return fmtDec(Collections.min(l.xs), l.s);
    }

    /** 最大値。値が無ければ null。 */
    public static String max(List<String> values) {
        try {
            return implMax(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MAX, new Object[] {values});
        }
    }

    private static String implMax(List<String> values) {
        DList l = parseDlist(values);
        if (l.xs.isEmpty()) {
            return null;
        }
        return fmtDec(Collections.max(l.xs), l.s);
    }

    /** 範囲（最大 − 最小）。値が無ければ null。 */
    public static String range(List<String> values) {
        try {
            return implRange(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_RANGE, new Object[] {values});
        }
    }

    private static String implRange(List<String> values) {
        DList l = parseDlist(values);
        if (l.xs.isEmpty()) {
            return null;
        }
        return fmtDec(Collections.max(l.xs).subtract(Collections.min(l.xs)), l.s);
    }

    /** 平均。値が無ければ null。 */
    public static String mean(List<String> values, int digits, int mode) {
        try {
            return implMean(values, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MEAN, new Object[] {values, digits, mode});
        }
    }

    private static String implMean(List<String> values, int digits, int mode) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (l.xs.isEmpty()) {
            return null;
        }
        return fmtDec(scaledDiv(total(l.xs), big(l.xs.size()), l.s, d, m), d);
    }

    /** 中央値。値が無ければ null。 */
    public static String median(List<String> values, int digits, int mode) {
        try {
            return implMedian(values, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MEDIAN, new Object[] {values, digits, mode});
        }
    }

    private static String implMedian(List<String> values, int digits, int mode) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (l.xs.isEmpty()) {
            return null;
        }
        List<BigInteger> ys = sorted(l.xs);
        int n = ys.size();
        if (n % 2 == 1) {
            return fmtDec(scaledDiv(ys.get(n / 2), BigInteger.ONE, l.s, d, m), d);
        }
        return fmtDec(scaledDiv(ys.get(n / 2 - 1).add(ys.get(n / 2)), TWO, l.s, d, m), d);
    }

    /** 最頻値（tie 0 は小さい方、1 は大きい方）。全部が 1 回ずつなら null。 */
    public static String mode(List<String> values, int tie) {
        try {
            return implMode(values, tie);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MODE, new Object[] {values, tie});
        }
    }

    private static String implMode(List<String> values, int tie) {
        DList l = parseDlist(values);
        int t = needFlag(tie);
        if (l.xs.isEmpty()) {
            return null;
        }
        Map<BigInteger, Integer> cnt = modeCounts(l.xs);
        int mx = Collections.max(cnt.values());
        if (mx == 1) {
            return null;
        }
        List<BigInteger> cands = new ArrayList<BigInteger>();
        for (Map.Entry<BigInteger, Integer> e : cnt.entrySet()) {
            if (e.getValue() == mx) {
                cands.add(e.getKey());
            }
        }
        Collections.sort(cands);
        return fmtDec(t == 0 ? cands.get(0) : cands.get(cands.size() - 1), l.s);
    }

    /** 最頻値の一覧（昇順）。全部が 1 回ずつなら null。 */
    public static List<String> modes(List<String> values) {
        try {
            return implModes(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MODES, new Object[] {values});
        }
    }

    private static List<String> implModes(List<String> values) {
        DList l = parseDlist(values);
        if (l.xs.isEmpty()) {
            return null;
        }
        Map<BigInteger, Integer> cnt = modeCounts(l.xs);
        int mx = Collections.max(cnt.values());
        if (mx == 1) {
            return null;
        }
        List<BigInteger> cands = new ArrayList<BigInteger>();
        for (Map.Entry<BigInteger, Integer> e : cnt.entrySet()) {
            if (e.getValue() == mx) {
                cands.add(e.getKey());
            }
        }
        Collections.sort(cands);
        List<String> out = new ArrayList<String>();
        for (BigInteger k : cands) {
            out.add(fmtDec(k, l.s));
        }
        return out;
    }

    /** 分位（方法 1〜9）。p は 0〜1 の小数（小数点以下 4 桁まで）。値が無ければ null。 */
    public static String quantile(List<String> values, String p, int method, int digits, int mode) {
        try {
            return implQuantile(values, p, method, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_QUANTILE, new Object[] {values, p, method, digits, mode});
        }
    }

    private static String implQuantile(List<String> values, String p, int method, int digits, int mode) {
        DList l = parseDlist(values);
        long[] pr = parseP(p);
        int meth = needMethod(method);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (l.xs.isEmpty()) {
            return null;
        }
        Rat q = quantileRat(sorted(l.xs), pr[0], pr[1], meth);
        return fmtDec(scaledDiv(q.num, q.den, l.s, d, m), d);
    }

    /** 四分位範囲（第 3 四分位 − 第 1 四分位）。値が無ければ null。 */
    public static String iqr(List<String> values, int method, int digits, int mode) {
        try {
            return implIqr(values, method, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_IQR, new Object[] {values, method, digits, mode});
        }
    }

    private static String implIqr(List<String> values, int method, int digits, int mode) {
        DList l = parseDlist(values);
        int meth = needMethod(method);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (l.xs.isEmpty()) {
            return null;
        }
        List<BigInteger> ys = sorted(l.xs);
        Rat q1 = quantileRat(ys, 1, 4, meth);
        Rat q3 = quantileRat(ys, 3, 4, meth);
        BigInteger num = q3.num.multiply(q1.den).subtract(q1.num.multiply(q3.den));
        return fmtDec(scaledDiv(num, q1.den.multiply(q3.den), l.s, d, m), d);
    }

    /** 分散（kind 0 は母分散、1 は不偏分散）。 */
    public static String variance(List<String> values, int kind, int digits, int mode) {
        try {
            return implVariance(values, kind, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_VARIANCE, new Object[] {values, kind, digits, mode});
        }
    }

    private static String implVariance(List<String> values, int kind, int digits, int mode) {
        DList l = parseDlist(values);
        int k = needFlag(kind);
        int d = pDigits(digits);
        int m = pMode(mode);
        int n = l.xs.size();
        if (n == 0 || (k == 1 && n < 2)) {
            return null;
        }
        BigInteger w = ss(l.xs);
        return fmtDec(scaledDiv(w, varDen(n, k), 2 * l.s, d, m), d);
    }

    /** 標準偏差（kind 0 は母集団、1 は不偏）。 */
    public static String stddev(List<String> values, int kind, int digits, int mode) {
        try {
            return implStddev(values, kind, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_STDDEV, new Object[] {values, kind, digits, mode});
        }
    }

    private static String implStddev(List<String> values, int kind, int digits, int mode) {
        DList l = parseDlist(values);
        int k = needFlag(kind);
        int d = pDigits(digits);
        int m = pMode(mode);
        int n = l.xs.size();
        if (n == 0 || (k == 1 && n < 2)) {
            return null;
        }
        BigInteger w = ss(l.xs);
        return fmtDec(sqrtRatioRound(w, varDen(n, k).multiply(pow10(2 * l.s)), d, m), d);
    }

    /** 共分散。件数が違えば INVALID。 */
    public static String covariance(List<String> xsIn, List<String> ysIn, int kind, int digits, int mode) {
        try {
            return implCovariance(xsIn, ysIn, kind, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_COVARIANCE, new Object[] {xsIn, ysIn, kind, digits, mode});
        }
    }

    private static String implCovariance(List<String> xsIn, List<String> ysIn, int kind, int digits, int mode) {
        DList x = parseDlist(xsIn);
        DList y = parseDlist(ysIn);
        int k = needFlag(kind);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (x.xs.size() != y.xs.size()) {
            throw HikariKitError.invalidMsg("件数が違います", StatsErrorCodes.COUNT_MISMATCH);
        }
        int n = x.xs.size();
        if (n == 0 || (k == 1 && n < 2)) {
            return null;
        }
        BigInteger tx = BigInteger.ZERO;
        BigInteger ty = BigInteger.ZERO;
        BigInteger q = BigInteger.ZERO;
        for (int i = 0; i < n; i++) {
            BigInteger rx = x.xs.get(i).subtract(x.xs.get(0));
            BigInteger ry = y.xs.get(i).subtract(y.xs.get(0));
            tx = tx.add(rx);
            ty = ty.add(ry);
            q = q.add(rx.multiply(ry));
        }
        BigInteger num = big(n).multiply(q).subtract(tx.multiply(ty));
        return fmtDec(scaledDiv(num, varDen(n, k), x.s + y.s, d, m), d);
    }

    /** 加重平均。重みの合計が 0 なら null。 */
    public static String weightedMean(List<String> values, List<String> weights, int digits, int mode) {
        try {
            return implWeightedMean(values, weights, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_WEIGHTED_MEAN, new Object[] {values, weights, digits, mode});
        }
    }

    private static String implWeightedMean(List<String> values, List<String> weights, int digits, int mode) {
        DList x = parseDlist(values);
        DList w = parseDlist(weights);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (x.xs.size() != w.xs.size()) {
            throw HikariKitError.invalidMsg("件数が違います", StatsErrorCodes.COUNT_MISMATCH);
        }
        for (BigInteger v : w.xs) {
            if (v.signum() < 0) {
                throw HikariKitError.invalidMsg("重みが負です", StatsErrorCodes.NEGATIVE_WEIGHT);
            }
        }
        if (x.xs.isEmpty()) {
            return null;
        }
        BigInteger num = BigInteger.ZERO;
        for (int i = 0; i < x.xs.size(); i++) {
            num = num.add(x.xs.get(i).multiply(w.xs.get(i)));
        }
        BigInteger tw = total(w.xs);
        if (tw.signum() == 0) {
            return null;
        }
        return fmtDec(scaledDiv(num, tw, x.s, d, m), d);
    }

    /** 平方根。負の値は INVALID。 */
    public static String sqrt(String value, int digits, int mode) {
        try {
            return implSqrt(value, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_SQRT, new Object[] {value, digits, mode});
        }
    }

    private static String implSqrt(String value, int digits, int mode) {
        Dec v = parseDec(value);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (v.m.signum() < 0) {
            throw HikariKitError.invalidMsg("負の値の平方根です", BizcoreErrorCodes.NEGATIVE_SQRT);
        }
        return fmtDec(sqrtRatioRound(v.m, pow10(v.sc), d, m), d);
    }

    /** 端数処理（小数点以下 digits 桁に）。 */
    public static String round(String value, int digits, int mode) {
        try {
            return implRound(value, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_ROUND, new Object[] {value, digits, mode});
        }
    }

    private static String implRound(String value, int digits, int mode) {
        Dec v = parseDec(value);
        int d = pDigits(digits);
        int m = pMode(mode);
        if (d >= v.sc) {
            return fmtDec(ck(v.m.multiply(pow10(d - v.sc))), d);
        }
        return fmtDec(Num.roundDiv(v.m, pow10(v.sc - d), m), d);
    }
}
