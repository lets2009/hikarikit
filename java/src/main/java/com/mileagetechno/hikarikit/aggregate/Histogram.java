package com.mileagetechno.hikarikit.aggregate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist;
import static com.mileagetechno.hikarikit.bizcore.Scaled.realign;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;
import static com.mileagetechno.hikarikit.bizcore.Scaled.sDec;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** 度数分布（aggregate.histogram.*）。 */
public final class Histogram {
    private Histogram() {
    }

    private static final int HIST_MAX = 10000;
    private static final List<String> KNOWN = Arrays.asList("width", "start", "right");

    /** 階級の番号。right 0 は [下限, 上限)、1 は (下限, 上限]。 */
    private static BigInteger classIndex(BigInteger x, BigInteger w, BigInteger st, int right) {
        BigInteger q = x.subtract(st);
        if (right == 0) {
            return Num.floorDiv(q, w);
        }
        return Num.floorDiv(q.negate(), w).negate().subtract(BigInteger.ONE);
    }

    /**
     * 度数分布 [下限, 上限, 件数]（空の階級も補う）。spec: width（階級の幅・必須・正）・start（階級の起点。既定 0）・right（既定 0）。
     * 階級が 10,000 を超えたら RANGE。
     */
    public static List<List<String>> bins(List<String> values, String spec) {
        try {
            return implBins(values, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_HISTOGRAM_BINS, new Object[] {values, spec});
        }
    }

    private static List<List<String>> implBins(List<String> values, String spec) {
        DList l = parseDlist(values);
        Map<String, String> sp = Spec.parse(spec, KNOWN, Arrays.asList("width"));
        Dec w0 = sDec(sp, "width");
        Dec s0 = sp.containsKey("start") ? sDec(sp, "start") : new Dec(BigInteger.ZERO, 0);
        int right = (int) Spec.specInt(sp, "right", 0L, 1L, 0L);
        if (w0.m.signum() <= 0) {
            throw HikariKitError.invalid("width", "階級の幅は正です", AggregateErrorCodes.BAD_CLASS_WIDTH);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (l.xs.isEmpty()) {
            return out;
        }
        int sh = Math.max(l.s, Math.max(w0.sc, s0.sc));
        List<BigInteger> xs2 = realign(l.xs, l.s, sh);
        BigInteger w = rescale(w0.m, w0.sc, sh);
        BigInteger st = rescale(s0.m, s0.sc, sh);
        List<BigInteger> ks = new ArrayList<BigInteger>();
        BigInteger k0 = null;
        BigInteger k1 = null;
        for (BigInteger x : xs2) {
            BigInteger k = classIndex(x, w, st, right);
            ks.add(k);
            k0 = k0 == null || k.compareTo(k0) < 0 ? k : k0;
            k1 = k1 == null || k.compareTo(k1) > 0 ? k : k1;
        }
        if (k1.subtract(k0).add(BigInteger.ONE).compareTo(BigInteger.valueOf(HIST_MAX)) > 0) {
            throw HikariKitError.range("階級が多すぎます", AggregateErrorCodes.TOO_MANY_CLASSES);
        }
        Map<BigInteger, Integer> cnt = new HashMap<BigInteger, Integer>();
        for (BigInteger k : ks) {
            Integer c = cnt.get(k);
            cnt.put(k, c == null ? 1 : c + 1);
        }
        for (BigInteger k = k0; k.compareTo(k1) <= 0; k = k.add(BigInteger.ONE)) {
            BigInteger lo = st.add(k.multiply(w));
            Integer c = cnt.get(k);
            out.add(new ArrayList<String>(Arrays.asList(fmtAns(lo, sh), fmtAns(lo.add(w), sh), Integer.toString(c == null ? 0 : c))));
        }
        return out;
    }

    /** 値 value の階級 [下限, 上限]。 */
    public static List<String> classOf(String value, String width, String start, int right) {
        try {
            return implClassOf(value, width, start, right);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_HISTOGRAM_CLASS_OF, new Object[] {value, width, start, right});
        }
    }

    private static List<String> implClassOf(String value, String width, String start, int right) {
        Dec v = parseDec(value);
        Dec w0 = parseDec(width);
        Dec s0 = parseDec(start);
        if (right < 0 || right > 1) {
            throw HikariKitError.invalidMsg("right は 0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        if (w0.m.signum() <= 0) {
            throw HikariKitError.invalidMsg("階級の幅は正です", AggregateErrorCodes.BAD_CLASS_WIDTH);
        }
        int sh = Math.max(v.sc, Math.max(w0.sc, s0.sc));
        BigInteger x = rescale(v.m, v.sc, sh);
        BigInteger w = rescale(w0.m, w0.sc, sh);
        BigInteger st = rescale(s0.m, s0.sc, sh);
        BigInteger k = classIndex(x, w, st, right);
        BigInteger lo = st.add(k.multiply(w));
        return new ArrayList<String>(Arrays.asList(fmtAns(lo, sh), fmtAns(lo.add(w), sh)));
    }
}
