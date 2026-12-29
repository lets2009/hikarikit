package com.mileagetechno.hikarikit.money;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
 *
 * <p>金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は {@link HikariKitMoneyException}。</p>
 */
public final class Tax {

    /** 扱う金額の絶対値の上限（この値未満） */
    public static final long LIMIT = 1_000_000_000_000_000L;

    private Tax() {
    }

    /** numerator / denominator を端数処理して整数にする（denominator は正） */
    public static long round(long numerator, long denominator, Rounding mode) {
        try {
            return implRound(numerator, denominator, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_ROUND, new Object[] {numerator, denominator, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static long implRound(long numerator, long denominator, Rounding mode) {
        if (denominator <= 0) {
            throw new HikariKitMoneyException(MoneyErrorCodes.DENOMINATOR_NOT_POSITIVE, "割る数は正にしてください");
        }
        if (numerator == Long.MIN_VALUE) {
            throw new HikariKitMoneyException(ComErrorCodes.INT64_MIN, "範囲外です");
        }
        long a = Math.abs(numerator);
        long q = a / denominator;
        long r = a % denominator;
        boolean up;
        switch (mode) {
            case DOWN:
                up = false;
                break;
            case UP:
                up = r > 0;
                break;
            case HALF_UP:
                up = r >= denominator - r; // 2r >= d（桁あふれしない書き方）
                break;
            default: // HALF_EVEN
                up = r > denominator - r || (r == denominator - r && q % 2 == 1);
                break;
        }
        long v = up ? q + 1 : q;
        return numerator < 0 ? -v : v;
    }

    /** 税抜金額の消費税（外税）。税込は net ＋ 戻り値 */
    public static long taxOfNet(long net, int rate, Rounding mode) {
        try {
            return implTaxOfNet(net, rate, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_TAX_OF_NET, new Object[] {net, rate, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static long implTaxOfNet(long net, int rate, Rounding mode) {
        checkAmount(net);
        checkRate(rate);
        return round(net * rate, 100, mode);
    }

    /** 税抜 → 税込 */
    public static long grossOfNet(long net, int rate, Rounding mode) {
        try {
            return implGrossOfNet(net, rate, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_GROSS_OF_NET, new Object[] {net, rate, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static long implGrossOfNet(long net, int rate, Rounding mode) {
        return net + taxOfNet(net, rate, mode);
    }

    /** 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値 */
    public static long taxInGross(long gross, int rate, Rounding mode) {
        try {
            return implTaxInGross(gross, rate, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_TAX_IN_GROSS, new Object[] {gross, rate, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static long implTaxInGross(long gross, int rate, Rounding mode) {
        checkAmount(gross);
        checkRate(rate);
        return round(gross * rate, 100 + rate, mode);
    }

    /** 税込 → 税抜 */
    public static long netOfGross(long gross, int rate, Rounding mode) {
        try {
            return implNetOfGross(gross, rate, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_NET_OF_GROSS, new Object[] {gross, rate, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static long implNetOfGross(long gross, int rate, Rounding mode) {
        return gross - taxInGross(gross, rate, mode);
    }

    // ---- インボイス ------------------------------------------------------

    /** 明細 1 行（税率と金額） */
    public static final class Line {
        final int rate;
        final long amount;

        public Line(int rate, long amount) {
            this.rate = rate;
            this.amount = amount;
        }
    }

    /** 税率ごとの合計 */
    public static final class RateTotal {
        private final int rate;
        private final long net;
        private final long tax;
        private final long gross;

        RateTotal(int rate, long net, long tax, long gross) {
            this.rate = rate;
            this.net = net;
            this.tax = tax;
            this.gross = gross;
        }

        public int rate() {
            return rate;
        }

        /** 税抜の合計 */
        public long net() {
            return net;
        }

        /** 消費税 */
        public long tax() {
            return tax;
        }

        /** 税込の合計 */
        public long gross() {
            return gross;
        }
    }

    /**
     * インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
     *
     * @param lines     明細（税率と金額）
     * @param inclusive true なら明細の金額は税込、false なら税抜
     * @return 税率の大きい順の合計（10% → 8% → …）
     */
    public static List<RateTotal> invoice(List<Line> lines, boolean inclusive, Rounding mode) {
        try {
            return implInvoice(lines, inclusive, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_INVOICE, new Object[] {lines, inclusive, mode == null ? null : (Object) Integer.valueOf(mode.code())});
        }
    }

    private static List<RateTotal> implInvoice(List<Line> lines, boolean inclusive, Rounding mode) {
        Map<Integer, Long> totals = new TreeMap<>(Collections.reverseOrder());
        for (Line l : lines) {
            checkAmount(l.amount);
            checkRate(l.rate);
            totals.merge(l.rate, l.amount, Long::sum); // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
        }
        List<RateTotal> out = new ArrayList<>();
        for (Map.Entry<Integer, Long> e : totals.entrySet()) {
            int rate = e.getKey();
            long t = e.getValue();
            if (inclusive) {
                long tax = taxInGross(t, rate, mode);
                out.add(new RateTotal(rate, t - tax, tax, t));
            } else {
                long tax = taxOfNet(t, rate, mode);
                out.add(new RateTotal(rate, t, tax, t + tax));
            }
        }
        return out;
    }

    static void checkAmount(long a) {
        if (a <= -LIMIT || a >= LIMIT) {
            throw new HikariKitMoneyException(MoneyErrorCodes.AMOUNT_OUT_OF_RANGE, "金額が範囲外です（絶対値 1,000 兆円未満）");
        }
    }

    static void checkRate(int rate) {
        if (rate < 0 || rate > 100) {
            throw new HikariKitMoneyException(MoneyErrorCodes.RATE_OUT_OF_RANGE, "税率が範囲外です（0〜100）");
        }
    }
}
