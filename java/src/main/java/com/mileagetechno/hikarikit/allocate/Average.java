package com.mileagetechno.hikarikit.allocate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.Decimal;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** 加重平均・移動平均法・総平均法。 */
public final class Average {
    private Average() {
    }

    private static final int QTY_SCALE = 3;

    /** 受払の 1 行（種類・数量×1000・金額）。 */
    private static final class Row {
        final boolean in;
        final BigInteger q;
        final BigInteger a;

        Row(boolean in, BigInteger q, BigInteger a) {
            this.in = in;
            this.q = q;
            this.a = a;
        }
    }

    private static BigInteger qty(String cell) {
        Dec.Dv d = Dec.parseDec(cell);
        if (d.frac > QTY_SCALE) {
            throw HikariKitError.invalidMsg("数量は小数点以下 3 桁までです", AllocateErrorCodes.QTY_TOO_MANY_DECIMALS);
        }
        BigInteger q = d.v.multiply(Dec.p10(QTY_SCALE - d.frac));
        if (q.signum() < 0) {
            throw HikariKitError.invalidMsg("数量が負です", AllocateErrorCodes.NEGATIVE_VALUE);
        }
        return q;
    }

    private static BigInteger amt(String cell) {
        Dec.Dv d = Dec.parseDec(cell);
        if (d.frac != 0 || d.v.signum() < 0) {
            throw HikariKitError.invalidMsg("金額は 0 以上の整数です", AllocateErrorCodes.AMOUNT_NOT_NONNEG_INTEGER);
        }
        return d.v;
    }

    private static List<Row> rows(List<List<String>> rows, boolean onlyIn) {
        if (rows.isEmpty()) {
            throw HikariKitError.invalidMsg("表が空です", AllocateErrorCodes.TABLE_EMPTY);
        }
        List<Row> out = new ArrayList<Row>();
        for (List<String> r : rows) {
            if (r.size() == 3 && r.get(0).equals("I")) {
                BigInteger q = qty(r.get(1));
                BigInteger a = amt(r.get(2));
                if (q.signum() <= 0) {
                    throw HikariKitError.invalidMsg("数量が 0 以下です", AllocateErrorCodes.QTY_NOT_POSITIVE);
                }
                out.add(new Row(true, q, a));
            } else if (r.size() == 2 && r.get(0).equals("O") && !onlyIn) {
                BigInteger q = qty(r.get(1));
                if (q.signum() <= 0) {
                    throw HikariKitError.invalidMsg("数量が 0 以下です", AllocateErrorCodes.QTY_NOT_POSITIVE);
                }
                out.add(new Row(false, q, BigInteger.ZERO));
            } else {
                throw HikariKitError.invalidMsg("受払の行の形が不正です", AllocateErrorCodes.BAD_LEDGER_ROW);
            }
        }
        return out;
    }

    private static BigInteger price(BigInteger a, BigInteger q, int ps, int mode) {
        return q.signum() > 0 ? Num.roundDiv(a.multiply(Dec.p10(ps + QTY_SCALE)), q, mode) : BigInteger.ZERO;
    }

    private static BigInteger pay(BigInteger qOut, BigInteger qAll, BigInteger aAll, BigInteger price, int ps, int mode) {
        if (qOut.equals(qAll)) {
            return aAll;
        }
        return aAll.min(Num.roundDiv(qOut.multiply(price), Dec.p10(ps + QTY_SCALE), mode));
    }

    /**
     * Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
     * 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は RANGE）。
     * 途中の最大は約 10^45 なので BigInteger で計算する。
     *
     * @param prices 単価の一覧
     * @param quantities 数量の一覧
     * @param scale 結果の小数点以下の桁数
     * @param rounding 端数処理
     * @return 加重平均の文字列
     */
    public static String weighted(List<String> prices, List<String> quantities, int scale, int rounding) {
        try {
            return implWeighted(prices, quantities, scale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_WEIGHTED, new Object[] {prices, quantities, scale, rounding});
        }
    }

    private static String implWeighted(List<String> prices, List<String> quantities, int scale, int rounding) {
        Dec.checkEnum(rounding, 4);
        List<Dec.Dv> pr = Dec.parseDecList(prices, 12, 6);
        List<Dec.Dv> qs = Dec.parseDecList(quantities, 12, 6);
        if (pr.isEmpty() || pr.size() != qs.size() || scale < 0 || scale > 6) {
            throw HikariKitError.invalidMsg("件数・桁数が不正です", AllocateErrorCodes.WEIGHTED_ARGS_INVALID);
        }
        for (Dec.Dv p : pr) {
            if (p.v.signum() < 0) {
                throw HikariKitError.invalidMsg("負の単価・数量です", AllocateErrorCodes.NEGATIVE_VALUE);
            }
        }
        for (Dec.Dv q : qs) {
            if (q.v.signum() < 0) {
                throw HikariKitError.invalidMsg("負の単価・数量です", AllocateErrorCodes.NEGATIVE_VALUE);
            }
        }
        int sp = 0;
        for (Dec.Dv p : pr) {
            sp = Math.max(sp, p.frac);
        }
        int sq = 0;
        for (Dec.Dv q : qs) {
            sq = Math.max(sq, q.frac);
        }
        BigInteger sumQ = BigInteger.ZERO;
        BigInteger num = BigInteger.ZERO;
        for (int i = 0; i < pr.size(); i++) {
            BigInteger p = pr.get(i).v.multiply(Dec.p10(sp - pr.get(i).frac));
            BigInteger q = qs.get(i).v.multiply(Dec.p10(sq - qs.get(i).frac));
            sumQ = sumQ.add(q);
            num = num.add(p.multiply(q));
        }
        if (sumQ.signum() == 0) {
            throw HikariKitError.invalidMsg("数量の合計が 0 です", AllocateErrorCodes.QTY_TOTAL_ZERO);
        }
        return Dec.fmtDecChecked(Num.roundDiv(num.multiply(Dec.p10(scale)), sumQ.multiply(Dec.p10(sp)), rounding), scale);
    }

    /**
     * 移動平均法の在庫の推移。rows は {"I", 数量, 受入金額}（受入）と {"O", 数量}（払出）の表。
     * 結果の各行は {在庫数量, 在庫金額, 平均単価, 払出金額}（文字列）。在庫数量・在庫金額が 10^15 以上は RANGE。
     *
     * @param rows 受払の表
     * @param priceScale 平均単価の小数点以下の桁数（0〜6）
     * @param rounding 端数処理
     * @return 推移の表
     */
    public static List<List<String>> moving(List<List<String>> rows, int priceScale, int rounding) {
        try {
            return implMoving(rows, priceScale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_MOVING, new Object[] {rows, priceScale, rounding});
        }
    }

    private static List<List<String>> implMoving(List<List<String>> rows, int priceScale, int rounding) {
        Dec.checkEnum(rounding, 4);
        Dec.needItems(rows);
        int ps = priceScale;
        if (ps < 0 || ps > 6) {
            throw HikariKitError.invalidMsg("平均単価の桁数が不正です", AllocateErrorCodes.PRICE_SCALE_OUT_OF_RANGE);
        }
        List<Row> rs = rows(rows, false);
        BigInteger q = BigInteger.ZERO;
        BigInteger a = BigInteger.ZERO;
        BigInteger price = BigInteger.ZERO;
        List<List<String>> out = new ArrayList<List<String>>();
        for (Row r : rs) {
            BigInteger pay = BigInteger.ZERO;
            if (r.in) {
                q = q.add(r.q);
                a = a.add(r.a);
                price = price(a, q, ps, rounding);
            } else {
                if (r.q.compareTo(q) > 0) {
                    throw HikariKitError.invalidMsg("在庫より多い払出です", AllocateErrorCodes.ISSUE_MORE_THAN_STOCK);
                }
                pay = pay(r.q, q, a, price, ps, rounding);
                q = q.subtract(r.q);
                a = a.subtract(pay);
                if (q.signum() == 0) {
                    price = BigInteger.ZERO;
                }
            }
            if (q.compareTo(Dec.AMOUNT_LIMIT) >= 0 || a.compareTo(Dec.AMOUNT_LIMIT) >= 0 || price.compareTo(Dec.FIXED_LIMIT) >= 0) {
                throw HikariKitError.range("在庫が範囲の外です", AllocateErrorCodes.STOCK_OUT_OF_RANGE);
            }
            out.add(Arrays.asList(Decimal.formatDecimal(q, QTY_SCALE), a.toString(), Decimal.formatDecimal(price, ps), pay.toString()));
        }
        return out;
    }

    /**
     * 総平均法。rows は {"I", 数量, 金額} の表（期首の繰越も I）。結果は {平均単価, 払出金額, 期末数量, 期末金額}（文字列）。
     *
     * @param rows 受入の表
     * @param issueQty 払出数量（小数点以下 3 桁まで）
     * @param priceScale 平均単価の小数点以下の桁数（0〜6）
     * @param rounding 端数処理
     * @return {平均単価, 払出金額, 期末数量, 期末金額}
     */
    public static List<String> total(List<List<String>> rows, String issueQty, int priceScale, int rounding) {
        try {
            return implTotal(rows, issueQty, priceScale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_TOTAL, new Object[] {rows, issueQty, priceScale, rounding});
        }
    }

    private static List<String> implTotal(List<List<String>> rows, String issueQty, int priceScale, int rounding) {
        Dec.checkEnum(rounding, 4);
        Dec.needItems(rows);
        Dec.Dv iqv = Dec.parseDec(issueQty);
        int ps = priceScale;
        if (ps < 0 || ps > 6) {
            throw HikariKitError.invalidMsg("平均単価の桁数が不正です", AllocateErrorCodes.PRICE_SCALE_OUT_OF_RANGE);
        }
        List<Row> rs = rows(rows, true);
        if (iqv.frac > QTY_SCALE || iqv.v.signum() < 0) {
            throw HikariKitError.invalidMsg("払出数量が不正です", AllocateErrorCodes.ISSUE_QTY_INVALID);
        }
        BigInteger iq = iqv.v.multiply(Dec.p10(QTY_SCALE - iqv.frac));
        BigInteger q = BigInteger.ZERO;
        BigInteger a = BigInteger.ZERO;
        for (Row r : rs) {
            q = q.add(r.q);
            a = a.add(r.a);
        }
        if (iq.compareTo(q) > 0) {
            throw HikariKitError.invalidMsg("払出数量が在庫より多いです", AllocateErrorCodes.ISSUE_MORE_THAN_STOCK);
        }
        if (q.compareTo(Dec.AMOUNT_LIMIT) >= 0 || a.compareTo(Dec.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("在庫が範囲の外です", AllocateErrorCodes.STOCK_OUT_OF_RANGE);
        }
        BigInteger price = price(a, q, ps, rounding);
        BigInteger pay = iq.signum() > 0 ? pay(iq, q, a, price, ps, rounding) : BigInteger.ZERO;
        return Arrays.asList(Dec.fmtDecChecked(price, ps), pay.toString(), Decimal.formatDecimal(q.subtract(iq), QTY_SCALE),
                a.subtract(pay).toString());
    }
}
