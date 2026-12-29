package com.mileagetechno.hikarikit.ranking;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.DIG_FRAC;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pDigits;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pMode;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist;
import static com.mileagetechno.hikarikit.bizcore.Scaled.sDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;

/** ABC 分析（ranking.abc.*）。分類・集計・パレート（累積構成比に達する件数）。 */
public final class Abc {
    private Abc() {
    }

    private static final BigInteger HUNDRED = BigInteger.valueOf(100);
    private static final BigInteger TEN_THOUSAND = BigInteger.valueOf(10000);
    private static final List<String> KNOWN = Arrays.asList("a", "b", "edge", "digits", "mode");
    private static final List<String> REQUIRED = Arrays.asList("a", "b");

    /** spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは INVALID@名前。 */
    private static BigInteger pct2(Map<String, String> sp, String name) {
        Dec v = sDec(sp, name);
        if (v.sc > 2) {
            throw HikariKitError.invalid(name, "小数点以下は 2 桁までです", RankingErrorCodes.PERCENT_TOO_MANY_DECIMALS);
        }
        return v.m.multiply(BigInteger.TEN.pow(2 - v.sc));
    }

    private static BigInteger pct2Arg(String s) {
        Dec v = parseDec(s);
        if (v.sc > 2) {
            throw HikariKitError.invalidMsg("小数点以下は 2 桁までです", RankingErrorCodes.PERCENT_TOO_MANY_DECIMALS);
        }
        return v.m.multiply(BigInteger.TEN.pow(2 - v.sc));
    }

    /**
     * ABC 分析。表 [名前, 金額] を金額の大きい順に並べ、[順位, 名前, 金額, 構成比, 累積構成比, 区分] を返す。
     * spec: a・b（境目の累積構成比 %。必須。会社・業界ごとに違うので既定値を持たない）・edge（0 は境目ちょうどを上の区分、1 は下の区分。既定 0）・
     * digits（既定 2）・mode（既定 1）。
     */
    public static List<List<String>> classify(List<List<String>> table, String spec) {
        try {
            return implClassify(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_CLASSIFY, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implClassify(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, KNOWN, REQUIRED);
        BigInteger a100 = pct2(sp, "a");
        BigInteger b100 = pct2(sp, "b");
        if (!(a100.signum() > 0 && a100.compareTo(b100) < 0 && b100.compareTo(TEN_THOUSAND) <= 0)) {
            throw HikariKitError.invalid("b", "境目は 0 < a < b <= 100 です", RankingErrorCodes.BAD_ABC_BOUNDARY);
        }
        int edge = (int) Spec.specInt(sp, "edge", 0L, 1L, 0L);
        int d = (int) Spec.specInt(sp, "digits", 0L, (long) DIG_FRAC, 2L);
        int m = (int) Spec.specInt(sp, "mode", 0L, 3L, 1L);
        DList l = Rank.colDec(rows, 1);
        for (BigInteger x : l.xs) {
            if (x.signum() < 0) {
                throw HikariKitError.invalidMsg("金額が負です", RankingErrorCodes.NEGATIVE_AMOUNT);
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        BigInteger total = BigInteger.ZERO;
        for (BigInteger x : l.xs) {
            total = total.add(x);
        }
        if (total.signum() == 0) {
            throw HikariKitError.invalidMsg("合計が 0 です", RankingErrorCodes.TOTAL_ZERO);
        }
        List<Integer> idx = Rank.orderIdx(l.xs, 0);
        BigInteger cum = BigInteger.ZERO;
        BigInteger aT = a100.multiply(total);
        BigInteger bT = b100.multiply(total);
        int rk = 0;
        for (int i : idx) {
            rk++;
            BigInteger before = cum;
            cum = cum.add(l.xs.get(i));
            BigInteger ref = edge == 0 ? cum : before;
            BigInteger lhs = ref.multiply(TEN_THOUSAND);
            String cls;
            if (edge == 0) {
                cls = lhs.compareTo(aT) <= 0 ? "A" : (lhs.compareTo(bT) <= 0 ? "B" : "C");
            } else {
                cls = lhs.compareTo(aT) < 0 ? "A" : (lhs.compareTo(bT) < 0 ? "B" : "C");
            }
            BigInteger share = scaledDiv(l.xs.get(i).multiply(HUNDRED), total, 0, d, m);
            BigInteger cs = scaledDiv(cum.multiply(HUNDRED), total, 0, d, m);
            out.add(new ArrayList<String>(Arrays.asList(Integer.toString(rk), rows.get(i).get(0), fmtDec(l.xs.get(i), l.s),
                    fmtDec(share, d), fmtDec(cs, d), cls)));
        }
        return out;
    }

    /** classify の結果を区分ごとに集計して [区分, 件数, 金額, 構成比] を返す（A・B・C の順）。金額の合計が 0 なら null。 */
    public static List<List<String>> summary(List<List<String>> result, int digits, int mode) {
        try {
            return implSummary(result, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_SUMMARY, new Object[] {result, digits, mode});
        }
    }

    private static List<List<String>> implSummary(List<List<String>> result, int digits, int mode) {
        List<List<String>> rows = needRows(result);
        int d = pDigits(digits);
        int m = pMode(mode);
        DList l = Rank.colDec(rows, 2);
        for (List<String> r : rows) {
            if (r.size() < 6 || !(r.get(5).equals("A") || r.get(5).equals("B") || r.get(5).equals("C"))) {
                throw HikariKitError.invalidMsg("classify の結果の形ではありません", RankingErrorCodes.BAD_CLASSIFY_RESULT);
            }
        }
        String[] cls = {"A", "B", "C"};
        long[] cnt = new long[3];
        BigInteger[] amt = {BigInteger.ZERO, BigInteger.ZERO, BigInteger.ZERO};
        BigInteger total = BigInteger.ZERO;
        for (int i = 0; i < rows.size(); i++) {
            int k = Arrays.asList(cls).indexOf(rows.get(i).get(5));
            cnt[k]++;
            amt[k] = amt[k].add(l.xs.get(i));
            total = total.add(l.xs.get(i));
        }
        if (total.signum() == 0) {
            return null;
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (int k = 0; k < 3; k++) {
            out.add(new ArrayList<String>(Arrays.asList(cls[k], Long.toString(cnt[k]), fmtAns(amt[k], l.s),
                    fmtDec(scaledDiv(amt[k].multiply(HUNDRED), total, 0, d, m), d))));
        }
        return out;
    }

    /** 累積構成比が pct %（0 より大きく 100 以下。小数点以下 2 桁まで）に達するまでの件数（金額の大きい順）。合計が 0 なら null。 */
    public static Integer paretoCount(List<String> values, String pct) {
        try {
            return implParetoCount(values, pct);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_PARETO_COUNT, new Object[] {values, pct});
        }
    }

    private static Integer implParetoCount(List<String> values, String pct) {
        DList l = parseDlist(values);
        BigInteger p = pct2Arg(pct);
        if (!(p.signum() > 0 && p.compareTo(TEN_THOUSAND) <= 0)) {
            throw HikariKitError.invalidMsg("累積構成比は 0 より大きく 100 以下です", RankingErrorCodes.BAD_PARETO_PERCENT);
        }
        BigInteger total = BigInteger.ZERO;
        for (BigInteger x : l.xs) {
            if (x.signum() < 0) {
                throw HikariKitError.invalidMsg("金額が負です", RankingErrorCodes.NEGATIVE_AMOUNT);
            }
            total = total.add(x);
        }
        if (total.signum() == 0) {
            return null;
        }
        List<BigInteger> ys = new ArrayList<BigInteger>(l.xs);
        Collections.sort(ys, Collections.reverseOrder());
        BigInteger cum = BigInteger.ZERO;
        BigInteger target = p.multiply(total);
        int k = 0;
        for (BigInteger x : ys) {
            k++;
            cum = cum.add(x);
            if (cum.multiply(TEN_THOUSAND).compareTo(target) >= 0) {
                return k;
            }
        }
        return l.xs.size();
    }
}
