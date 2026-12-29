package com.mileagetechno.hikarikit.allocate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.money.Rounding;
import com.mileagetechno.hikarikit.money.Tax;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

/** 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）。 */
public final class Split {
    private Split() {
    }

    private static final int REMAINDER_MODES = 4;

    private static List<BigInteger> splitAbs(BigInteger total, final List<BigInteger> w, int mode) {
        BigInteger s = BigInteger.ZERO;
        for (BigInteger x : w) {
            s = s.add(x);
        }
        int n = w.size();
        List<Integer> pos = new ArrayList<Integer>();
        for (int i = 0; i < n; i++) {
            if (w.get(i).signum() > 0) {
                pos.add(Integer.valueOf(i));
            }
        }
        BigInteger[] shares = new BigInteger[n];
        BigInteger got = BigInteger.ZERO;
        if (mode == 3) {
            for (int i = 0; i < n; i++) {
                shares[i] = Num.roundDiv(total.multiply(w.get(i)), s, 1);
                got = got.add(shares[i]);
            }
            int last = pos.get(pos.size() - 1).intValue();
            shares[last] = shares[last].add(total.subtract(got));
            if (shares[last].signum() < 0) {
                throw HikariKitError.range("調整した値が負になります", AllocateErrorCodes.ADJUSTED_NEGATIVE);
            }
            return Arrays.asList(shares);
        }
        for (int i = 0; i < n; i++) {
            shares[i] = total.multiply(w.get(i)).divide(s);
            got = got.add(shares[i]);
        }
        BigInteger rem = total.subtract(got);
        if (mode == 0) {
            final BigInteger tot = total;
            final BigInteger sum = s;
            List<Integer> order = new ArrayList<Integer>(pos);
            Collections.sort(order, new Comparator<Integer>() {
                @Override
                public int compare(Integer a, Integer b) {
                    BigInteger ra = tot.multiply(w.get(a.intValue())).mod(sum);
                    BigInteger rb = tot.multiply(w.get(b.intValue())).mod(sum);
                    int c = rb.compareTo(ra);
                    return c != 0 ? c : a.compareTo(b);
                }
            });
            int k = rem.intValue();
            for (int j = 0; j < k; j++) { // 余り k は 1 以上 order.size() 未満（切り捨ての端数の合計）
                int i = order.get(j).intValue();
                shares[i] = shares[i].add(BigInteger.ONE);
            }
        } else if (mode == 1) {
            int first = pos.get(0).intValue();
            shares[first] = shares[first].add(rem);
        } else {
            int last = pos.get(pos.size() - 1).intValue();
            shares[last] = shares[last].add(rem);
        }
        return Arrays.asList(shares);
    }

    private static List<Long> toLongs(List<BigInteger> xs) {
        List<Long> out = new ArrayList<Long>();
        for (BigInteger x : xs) {
            out.add(Long.valueOf(x.longValueExact()));
        }
        return out;
    }

    private static List<BigInteger> byRatioBig(BigInteger total, List<BigInteger> weights, int mode) {
        Dec.checkEnum(mode, REMAINDER_MODES);
        BigInteger sum = BigInteger.ZERO;
        boolean neg = false;
        for (BigInteger x : weights) {
            sum = sum.add(x);
            if (x.signum() < 0) {
                neg = true;
            }
        }
        if (weights.isEmpty() || neg || sum.signum() == 0) {
            throw HikariKitError.invalidMsg("重みが不正です", AllocateErrorCodes.WEIGHTS_INVALID);
        }
        Dec.amountOk(total);
        if (sum.compareTo(Dec.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("重みの合計が範囲の外です", AllocateErrorCodes.SUM_OUT_OF_RANGE);
        }
        List<BigInteger> sh = splitAbs(total.abs(), weights, mode);
        if (total.signum() < 0) {
            List<BigInteger> out = new ArrayList<BigInteger>();
            for (BigInteger x : sh) {
                out.add(x.negate());
            }
            return out;
        }
        return sh;
    }

    private static List<BigInteger> bigs(List<Long> xs) {
        List<BigInteger> out = new ArrayList<BigInteger>();
        for (Long x : xs) {
            out.add(BigInteger.valueOf(x.longValue()));
        }
        return out;
    }

    /**
     * total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
     * 重みが空・負・合計 0 は INVALID。|total| が 10^15 以上・重みの合計が 10^15 以上・要素 1000 超は RANGE（3 は調整が負になっても RANGE）。
     *
     * @param total 配る金額
     * @param weights 重み
     * @param remainder 端数の寄せ方
     * @return 配った金額の一覧
     */
    public static List<Long> byRatio(long total, List<Long> weights, int remainder) {
        try {
            return implByRatio(total, weights, remainder);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_BY_RATIO, new Object[] {total, weights, remainder});
        }
    }

    private static List<Long> implByRatio(long total, List<Long> weights, int remainder) {
        Dec.checkEnum(remainder, REMAINDER_MODES);
        Num.checkLongArg(total);
        Dec.checkLongs(weights);
        Dec.needItems(weights);
        return toLongs(byRatioBig(BigInteger.valueOf(total), bigs(weights), remainder));
    }

    /**
     * total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
     * n が 1 未満は INVALID、n が 1000 超・|total| が 10^15 以上は RANGE。負の total は符号を戻す。
     *
     * @param total 配る金額
     * @param n 人数
     * @param remainder 端数の寄せ方
     * @return 配った金額の一覧
     */
    public static List<Long> equal(long total, int n, int remainder) {
        try {
            return implEqual(total, n, remainder);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_EQUAL, new Object[] {total, n, remainder});
        }
    }

    private static List<Long> implEqual(long total, int n, int remainder) {
        Dec.checkEnum(remainder, 4);
        Num.checkLongArg(total);
        if (n < 1) {
            throw HikariKitError.invalidMsg("人数が 1 未満です", AllocateErrorCodes.PEOPLE_LESS_THAN_1);
        }
        Dec.amountOk(BigInteger.valueOf(total));
        if (n > 1000) {
            throw HikariKitError.range("人数が多すぎます", AllocateErrorCodes.PEOPLE_TOO_MANY);
        }
        long a = Math.abs(total);
        long q = a / n;
        long r = a % n;
        long[] out = new long[n];
        Arrays.fill(out, q);
        if (remainder == 0) {
            for (int i = 0; i < r; i++) {
                out[i] += 1;
            }
        } else if (remainder == 1) {
            for (int i = 0; i < r; i++) {
                out[n - 1 - i] += 1;
            }
        } else if (remainder == 2) {
            out[0] += r;
        } else {
            out[n - 1] += r;
        }
        List<Long> res = new ArrayList<Long>();
        for (long x : out) {
            res.add(Long.valueOf(total < 0 ? -x : x));
        }
        return res;
    }

    /**
     * 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
     * amounts は 0 以上の整数の一覧（空は INVALID）、0 ≤ discount ≤ 合計（外は INVALID）。合計が 0 なら全部 0。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる（行の金額を超える分は次の行へ回す）・
     * 3 四捨五入して最後で調整（0 未満・行の金額超えは前の行へ順に回す）。範囲の上限（10^15 など）は見ない
     * （呼び出し側の関数が決める。tsuhan が使う内部 API）。
     *
     * @param amounts 明細の金額
     * @param discount 値引きの合計
     * @param remainder 端数の寄せ方
     * @return 行ごとの値引き額
     */
    public static List<Long> discountShares(List<Long> amounts, long discount, int remainder) {
        Dec.checkEnum(remainder, REMAINDER_MODES);
        Dec.checkLongs(amounts);
        Num.checkLongArg(discount);
        if (amounts.isEmpty() || anyNegative(amounts) || discount < 0
                || BigInteger.valueOf(discount).compareTo(Dec.sum(amounts)) > 0) {
            throw HikariKitError.invalidMsg("明細・値引きが不正です", AllocateErrorCodes.LINES_DISCOUNT_INVALID);
        }
        return toLongs(discountSharesBig(bigs(amounts), BigInteger.valueOf(discount), remainder));
    }

    private static boolean anyNegative(List<Long> xs) {
        for (Long x : xs) {
            if (x.longValue() < 0) {
                return true;
            }
        }
        return false;
    }

    /**
     * 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す。
     * 明細が空・負の金額・値引きが負・値引きが合計より大きいは INVALID。値引き 0 はそのまま返す。
     * 値引き・明細の合計が 10^15 以上・明細 1000 超は RANGE。
     *
     * @param amounts 明細の金額
     * @param discount 値引きの合計
     * @param remainder 端数の寄せ方
     * @return 値引き後の金額の一覧
     */
    public static List<Long> discount(List<Long> amounts, long discount, int remainder) {
        try {
            return implDiscount(amounts, discount, remainder);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_DISCOUNT, new Object[] {amounts, discount, remainder});
        }
    }

    private static List<Long> implDiscount(List<Long> amounts, long discount, int remainder) {
        Dec.checkEnum(remainder, REMAINDER_MODES);
        Dec.checkLongs(amounts);
        Num.checkLongArg(discount);
        Dec.needItems(amounts);
        BigInteger total = Dec.sum(amounts);
        if (amounts.isEmpty() || anyNegative(amounts) || discount < 0 || BigInteger.valueOf(discount).compareTo(total) > 0) {
            throw HikariKitError.invalidMsg("明細・値引きが不正です", AllocateErrorCodes.LINES_DISCOUNT_INVALID);
        }
        if (discount == 0) {
            return new ArrayList<Long>(amounts);
        }
        BigInteger d = BigInteger.valueOf(discount);
        Dec.amountOk(d);
        if (total.compareTo(Dec.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("明細の合計が範囲の外です", AllocateErrorCodes.SUM_OUT_OF_RANGE);
        }
        List<BigInteger> sh = discountSharesBig(bigs(amounts), d, remainder);
        List<Long> out = new ArrayList<Long>();
        for (int i = 0; i < sh.size(); i++) {
            out.add(Long.valueOf(amounts.get(i).longValue() - sh.get(i).longValueExact()));
        }
        return out;
    }

    /**
     * 税抜の合計に 1 回だけ消費税を計算し（money の Tax.taxOfNet）、その税を明細の税抜金額の比で配る。
     * 行は {税抜, 消費税, 税込}（文字列）。税率 0〜100 以外・明細が空・負の金額は INVALID、合計が 10^15 以上は RANGE。合計 0 なら全行 0。
     *
     * @param nets 明細の税抜金額
     * @param rate 税率（%）
     * @param rounding 消費税の端数処理（0〜3）
     * @param remainder 税の配り方
     * @return 行ごとの {税抜, 消費税, 税込}
     */
    public static List<List<String>> taxToLines(List<Long> nets, int rate, int rounding, int remainder) {
        try {
            return implTaxToLines(nets, rate, rounding, remainder);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_TAX_TO_LINES, new Object[] {nets, rate, rounding, remainder});
        }
    }

    private static List<List<String>> implTaxToLines(List<Long> nets, int rate, int rounding, int remainder) {
        Dec.checkEnum(rounding, 4);
        Dec.checkEnum(remainder, REMAINDER_MODES);
        Dec.checkLongs(nets);
        Dec.needItems(nets);
        if (nets.isEmpty() || anyNegative(nets) || rate < 0 || rate > 100) {
            throw HikariKitError.invalidMsg("明細・税率が不正です", AllocateErrorCodes.LINES_TAX_INVALID);
        }
        BigInteger total = Dec.sum(nets);
        Dec.amountOk(total);
        long tax = Tax.taxOfNet(total.longValue(), rate, Rounding.ofCode(rounding));
        List<BigInteger> sh;
        if (total.signum() > 0) {
            sh = byRatioBig(BigInteger.valueOf(tax), bigs(nets), remainder);
        } else {
            sh = new ArrayList<BigInteger>();
            for (int i = 0; i < nets.size(); i++) {
                sh.add(BigInteger.ZERO);
            }
        }
        List<List<String>> rows = new ArrayList<List<String>>();
        for (int i = 0; i < nets.size(); i++) {
            BigInteger n = BigInteger.valueOf(nets.get(i).longValue());
            rows.add(Arrays.asList(n.toString(), sh.get(i).toString(), n.add(sh.get(i)).toString()));
        }
        return rows;
    }

    private static List<BigInteger> discountSharesBig(final List<BigInteger> amounts, final BigInteger disc, int mode) {
        int n = amounts.size();
        final BigInteger total = Dec.sumBig(amounts);
        BigInteger[] sh = new BigInteger[n];
        if (disc.signum() == 0 || total.signum() == 0) {
            Arrays.fill(sh, BigInteger.ZERO);
            return Arrays.asList(sh);
        }
        if (mode == 3) {
            BigInteger got = BigInteger.ZERO;
            for (int i = 0; i < n; i++) {
                sh[i] = Num.roundDiv(disc.multiply(amounts.get(i)), total, 1);
                got = got.add(sh[i]);
            }
            BigInteger carry = disc.subtract(got);
            for (int i = n - 1; i >= 0; i--) {
                BigInteger v = sh[i].add(carry);
                BigInteger c = v.max(BigInteger.ZERO).min(amounts.get(i));
                sh[i] = c;
                carry = v.subtract(c);
            }
            return Arrays.asList(sh);
        }
        BigInteger got = BigInteger.ZERO;
        for (int i = 0; i < n; i++) {
            sh[i] = disc.multiply(amounts.get(i)).divide(total);
            got = got.add(sh[i]);
        }
        BigInteger rem = disc.subtract(got);
        if (mode == 0) {
            List<Integer> order = new ArrayList<Integer>();
            for (int i = 0; i < n; i++) {
                if (amounts.get(i).signum() > 0) {
                    order.add(Integer.valueOf(i));
                }
            }
            Collections.sort(order, new Comparator<Integer>() {
                @Override
                public int compare(Integer a, Integer b) {
                    BigInteger ra = disc.multiply(amounts.get(a.intValue())).mod(total);
                    BigInteger rb = disc.multiply(amounts.get(b.intValue())).mod(total);
                    int c = rb.compareTo(ra);
                    return c != 0 ? c : a.compareTo(b);
                }
            });
            int k = rem.intValue();
            for (int j = 0; j < k; j++) { // 余り k は 1 以上 order.size() 未満（切り捨ての端数の合計）
                int i = order.get(j).intValue();
                sh[i] = sh[i].add(BigInteger.ONE);
            }
        } else {
            for (int step = 0; step < n; step++) {
                int i = mode == 1 ? step : n - 1 - step;
                BigInteger take = rem.min(amounts.get(i).subtract(sh[i]));
                sh[i] = sh[i].add(take);
                rem = rem.subtract(take);
            }
        }
        return Arrays.asList(sh);
    }
}
