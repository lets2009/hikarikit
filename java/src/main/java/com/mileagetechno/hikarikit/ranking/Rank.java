package com.mileagetechno.hikarikit.ranking;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.N_MAX;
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
import static com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv;
import static com.mileagetechno.hikarikit.bizcore.Scaled.sqrtRatioRound;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

/**
 * 順位づけ（ranking.rank.*）。順位・上位 n 件・百分位順位・偏差値。
 * 仕様は docs/analytics.md・docs/analytics-design.md。
 */
public final class Rank {
    private Rank() {
    }

    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    static DList colDec(List<List<String>> rows, int c) {
        List<Dec> ps = new ArrayList<Dec>();
        for (List<String> r : rows) {
            if (r.size() <= c) {
                throw HikariKitError.invalidMsg("行の列が足りません", RankingErrorCodes.ROW_TOO_SHORT);
            }
            ps.add(parseDec(r.get(c)));
        }
        if (ps.isEmpty()) {
            return new DList(new ArrayList<BigInteger>(), 0);
        }
        int s = 0;
        for (Dec p : ps) {
            s = Math.max(s, p.sc);
        }
        List<BigInteger> out = new ArrayList<BigInteger>();
        for (Dec p : ps) {
            out.add(rescale(p.m, p.sc, s));
        }
        return new DList(out, s);
    }

    private static int need01(int v) {
        if (v < 0 || v > 1) {
            throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        return v;
    }

    private static int needTies(int v) {
        if (v < 0 || v > 3) {
            throw HikariKitError.invalidMsg("同順位の付け方は 0〜3 です", ComErrorCodes.BAD_ENUM);
        }
        return v;
    }

    /** 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。 */
    static List<Integer> orderIdx(final List<BigInteger> xs, int order) {
        List<Integer> idx = new ArrayList<Integer>();
        for (int i = 0; i < xs.size(); i++) {
            idx.add(i);
        }
        final boolean desc = order == 0;
        Collections.sort(idx, new Comparator<Integer>() {
            @Override
            public int compare(Integer p, Integer q) {
                int c = xs.get(p).compareTo(xs.get(q));
                if (desc) {
                    c = -c;
                }
                return c != 0 ? c : Integer.compare(p, q);
            }
        });
        return idx;
    }

    /** 各要素の順位（文字列）を入力の順に、並びと一緒に返す。 */
    private static final class Ranked {
        final String[] out;
        final List<Integer> idx;

        Ranked(String[] out, List<Integer> idx) {
            this.out = out;
            this.idx = idx;
        }
    }

    private static Ranked ranks(List<BigInteger> xs, int order, int ties) {
        List<Integer> idx = orderIdx(xs, order);
        String[] out = new String[xs.size()];
        int pos = 0;
        long dense = 0;
        while (pos < idx.size()) {
            int q = pos;
            while (q < idx.size() && xs.get(idx.get(q)).equals(xs.get(idx.get(pos)))) {
                q++;
            }
            dense++;
            int k = q - pos;
            for (int t = pos; t < q; t++) {
                String r;
                if (ties == 0) {
                    r = Long.toString(pos + 1L);
                } else if (ties == 1) {
                    r = Long.toString(dense);
                } else if (ties == 2) {
                    long v2 = 2L * (pos + 1) + k - 1;
                    r = (v2 / 2) + "." + (v2 % 2 != 0 ? 5 : 0);
                } else {
                    r = Long.toString(t + 1L);
                }
                out[idx.get(t)] = r;
            }
            pos = q;
        }
        return new Ranked(out, idx);
    }

    /** n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。 */
    private static BigInteger[] ss(List<BigInteger> xs) {
        BigInteger t = BigInteger.ZERO;
        BigInteger q = BigInteger.ZERO;
        for (BigInteger x : xs) {
            BigInteger r = x.subtract(xs.get(0));
            t = t.add(r);
            q = q.add(r.multiply(r));
        }
        return new BigInteger[] {BigInteger.valueOf(xs.size()).multiply(q).subtract(t.multiply(t)), t};
    }

    /** 順位（order 0 は大きい順・1 は小さい順。ties 0〜3 は同順位の付け方）。 */
    public static List<String> rank(List<String> values, int order, int ties) {
        try {
            return implRank(values, order, ties);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_RANK, new Object[] {values, order, ties});
        }
    }

    private static List<String> implRank(List<String> values, int order, int ties) {
        DList l = parseDlist(values);
        int o = need01(order);
        int t = needTies(ties);
        return Arrays.asList(ranks(l.xs, o, t).out);
    }

    /** 表（名前, 値）に順位を付け、順位の順に並べて [名前, 値, 順位] を返す。 */
    public static List<List<String>> rankTable(List<List<String>> table, int order, int ties) {
        try {
            return implRankTable(table, order, ties);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_RANK_TABLE, new Object[] {table, order, ties});
        }
    }

    private static List<List<String>> implRankTable(List<List<String>> table, int order, int ties) {
        List<List<String>> rows = needRows(table);
        int o = need01(order);
        int t = needTies(ties);
        DList l = colDec(rows, 1);
        Ranked rk = ranks(l.xs, o, t);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int i : rk.idx) {
            out.add(new ArrayList<String>(Arrays.asList(rows.get(i).get(0), rows.get(i).get(1), rk.out[i])));
        }
        return out;
    }

    /** 上位 n 件 [順位, 名前, 値]。withTies なら n 件目と同じ値は含める。 */
    public static List<List<String>> topN(List<List<String>> table, int n, int order, boolean withTies) {
        try {
            return implTopN(table, n, order, withTies);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_TOP_N, new Object[] {table, n, order, withTies});
        }
    }

    private static List<List<String>> implTopN(List<List<String>> table, int n, int order, boolean withTies) {
        List<List<String>> rows = needRows(table);
        if (n < 0) {
            throw HikariKitError.invalidMsg("件数が負です", RankingErrorCodes.TOP_N_NEGATIVE);
        }
        if (n > N_MAX) {
            throw HikariKitError.range("件数が多すぎます", RankingErrorCodes.TOP_N_TOO_LARGE);
        }
        int o = need01(order);
        DList l = colDec(rows, 1);
        Ranked rk = ranks(l.xs, o, 0);
        List<List<String>> out = new ArrayList<List<String>>();
        if (n == 0 || rows.isEmpty()) {
            return out;
        }
        int cut = Math.min(n, rk.idx.size());
        if (withTies) {
            while (cut < rk.idx.size() && l.xs.get(rk.idx.get(cut)).equals(l.xs.get(rk.idx.get(cut - 1)))) {
                cut++;
            }
        }
        for (int p = 0; p < cut; p++) {
            int i = rk.idx.get(p);
            out.add(new ArrayList<String>(Arrays.asList(rk.out[i], rows.get(i).get(0), rows.get(i).get(1))));
        }
        return out;
    }

    /** 百分位順位（value より小さい値の割合。value が一覧に無い・2 件未満は null）。 */
    public static String percentRank(List<String> values, String value, int digits, int mode) {
        try {
            return implPercentRank(values, value, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_PERCENT_RANK, new Object[] {values, value, digits, mode});
        }
    }

    private static String implPercentRank(List<String> values, String value, int digits, int mode) {
        DList l = parseDlist(values);
        Dec v = parseDec(value);
        int d = pDigits(digits);
        int m = pMode(mode);
        int s2 = Math.max(l.s, v.sc);
        List<BigInteger> xs2 = realign(l.xs, l.s, s2);
        BigInteger v2 = rescale(v.m, v.sc, s2);
        int n = xs2.size();
        if (n < 2 || !xs2.contains(v2)) {
            return null;
        }
        long less = 0;
        for (BigInteger x : xs2) {
            if (x.compareTo(v2) < 0) {
                less++;
            }
        }
        return fmtDec(scaledDiv(BigInteger.valueOf(less).multiply(BigInteger.valueOf(100)),
                BigInteger.valueOf(n - 1L), 0, d, m), d);
    }

    /** 偏差値（平均 50・標準偏差 10。母標準偏差）。全部同じ値なら 50。 */
    public static List<String> deviationScore(List<String> values, int digits, int mode) {
        try {
            return implDeviationScore(values, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_DEVIATION_SCORE, new Object[] {values, digits, mode});
        }
    }

    private static List<String> implDeviationScore(List<String> values, int digits, int mode) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        int m = pMode(mode);
        int n = l.xs.size();
        List<String> out = new ArrayList<String>();
        if (n == 0) {
            return out;
        }
        BigInteger[] wt = ss(l.xs);
        BigInteger w = wt[0];
        BigInteger tt = wt[1];
        BigInteger base = BigInteger.valueOf(50).multiply(pow10(d));
        BigInteger bn = BigInteger.valueOf(n);
        for (BigInteger x : l.xs) {
            if (w.signum() == 0) {
                out.add(fmtDec(base, d));
                continue;
            }
            BigInteger dev = bn.multiply(x.subtract(l.xs.get(0))).subtract(tt);   // n·x − Σx。dev² は最大約 10^41（137 ビット）
            BigInteger v = sqrtRatioRound(dev.multiply(dev), w, d + 1, m);
            out.add(fmtAns(base.add(dev.signum() < 0 ? v.negate() : v), d));
        }
        return out;
    }
}
