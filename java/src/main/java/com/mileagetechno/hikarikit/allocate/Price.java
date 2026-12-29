package com.mileagetechno.hikarikit.allocate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** 単価・掛け率・値引き・利益率・値入率。金額は整数（円）。小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら RANGE）。 */
public final class Price {
    private Price() {
    }

    private static final BigInteger HUNDRED = BigInteger.valueOf(100);

    /**
     * 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| が 10^15 以上は RANGE。
     * rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
     *
     * @param unitPrice 単価
     * @param quantity 数量
     * @param rounding 端数処理
     * @return 金額（円）
     */
    public static long lineTotal(String unitPrice, String quantity, int rounding) {
        try {
            return implLineTotal(unitPrice, quantity, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_LINE_TOTAL, new Object[] {unitPrice, quantity, rounding});
        }
    }

    private static long implLineTotal(String unitPrice, String quantity, int rounding) {
        Dec.checkEnum(rounding, 4);
        Dec.Dv p = Dec.parseDec(unitPrice);
        Dec.Dv q = Dec.parseDec(quantity);
        return Dec.amountOk(Num.roundDiv(p.v.multiply(q.v), Dec.p10(p.frac + q.frac), rounding)).longValue();
    }

    /**
     * 金額 × 掛け率（%の小数。7 掛けは 70）。rate は 0 以上（100 を超えてよい）、負は INVALID。金額・結果は 10^15 未満。
     *
     * @param amount 金額
     * @param rate 掛け率（%）
     * @param rounding 端数処理
     * @return 金額（円）
     */
    public static long applyRate(long amount, String rate, int rounding) {
        try {
            return implApplyRate(amount, rate, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_APPLY_RATE, new Object[] {amount, rate, rounding});
        }
    }

    private static long implApplyRate(long amount, String rate, int rounding) {
        Dec.checkEnum(rounding, 4);
        Num.checkLongArg(amount);
        Dec.Dv r = Dec.parseDec(rate);
        if (r.v.signum() < 0) {
            throw HikariKitError.invalidMsg("掛け率が負です", AllocateErrorCodes.NEGATIVE_VALUE);
        }
        BigInteger a = Dec.amountOk(BigInteger.valueOf(amount));
        return Dec.amountOk(Num.roundDiv(a.multiply(r.v), HUNDRED.multiply(Dec.p10(r.frac)), rounding)).longValue();
    }

    /**
     * 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
     * kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は INVALID。
     *
     * @param amount 金額
     * @param kind 0 率・1 額
     * @param value 率（%）または額
     * @param rounding 端数処理
     * @return 値引き後の金額
     */
    public static long discount(long amount, int kind, String value, int rounding) {
        try {
            return implDiscount(amount, kind, value, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_DISCOUNT, new Object[] {amount, kind, value, rounding});
        }
    }

    private static long implDiscount(long amount, int kind, String value, int rounding) {
        Dec.checkEnum(kind, 2);
        Dec.checkEnum(rounding, 4);
        Num.checkLongArg(amount);
        Dec.Dv v = Dec.parseDec(value);
        BigInteger a = BigInteger.valueOf(amount);
        if (a.signum() < 0 || v.v.signum() < 0) {
            throw HikariKitError.invalidMsg("金額・値が負です", AllocateErrorCodes.NEGATIVE_VALUE);
        }
        BigInteger d = null;
        if (kind == 0) {
            if (v.v.compareTo(HUNDRED.multiply(Dec.p10(v.frac))) > 0) {
                throw HikariKitError.invalidMsg("率が 100 を超えています", AllocateErrorCodes.DISCOUNT_RATE_OVER_100);
            }
        } else {
            if (v.frac != 0 || v.v.compareTo(a) > 0) {
                throw HikariKitError.invalidMsg("値引きの額が不正です", AllocateErrorCodes.DISCOUNT_AMOUNT_INVALID);
            }
            d = v.v;
        }
        Dec.amountOk(a);
        if (d == null) {
            d = Num.roundDiv(a.multiply(v.v), HUNDRED.multiply(Dec.p10(v.frac)), rounding);
        }
        return a.subtract(d).longValue();
    }

    /**
     * 利益率（%）→ 値入率（%）。値入率 = 利益率 ÷ (100 − 利益率) × 100。利益率 100 以上は INVALID（負は可）。
     * 結果は小数点以下 scale 桁（0〜9）の文字列。
     *
     * @param margin 利益率（%）
     * @param scale 結果の小数点以下の桁数
     * @param rounding 端数処理
     * @return 値入率（%）の文字列
     */
    public static String marginToMarkup(String margin, int scale, int rounding) {
        try {
            return implMarginToMarkup(margin, scale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_MARGIN_TO_MARKUP, new Object[] {margin, scale, rounding});
        }
    }

    private static String implMarginToMarkup(String margin, int scale, int rounding) {
        Dec.checkEnum(rounding, 4);
        Dec.Dv m = Dec.parseDec(margin);
        BigInteger one = HUNDRED.multiply(Dec.p10(m.frac));
        if (scale < 0 || scale > 9 || m.v.compareTo(one) >= 0) {
            throw HikariKitError.invalidMsg("桁数・利益率が不正です", AllocateErrorCodes.MARGIN_INVALID);
        }
        return Dec.fmtDecChecked(
                Num.roundDiv(HUNDRED.multiply(m.v).multiply(Dec.p10(scale)), one.subtract(m.v), rounding), scale);
    }

    /**
     * 値入率（%）→ 利益率（%）。利益率 = 値入率 ÷ (100 + 値入率) × 100。値入率が −100 以下は INVALID。
     *
     * @param markup 値入率（%）
     * @param scale 結果の小数点以下の桁数
     * @param rounding 端数処理
     * @return 利益率（%）の文字列
     */
    public static String markupToMargin(String markup, int scale, int rounding) {
        try {
            return implMarkupToMargin(markup, scale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_MARKUP_TO_MARGIN, new Object[] {markup, scale, rounding});
        }
    }

    private static String implMarkupToMargin(String markup, int scale, int rounding) {
        Dec.checkEnum(rounding, 4);
        Dec.Dv u = Dec.parseDec(markup);
        BigInteger one = HUNDRED.multiply(Dec.p10(u.frac));
        if (scale < 0 || scale > 9 || one.add(u.v).signum() <= 0) {
            throw HikariKitError.invalidMsg("桁数・値入率が不正です", AllocateErrorCodes.MARKUP_INVALID);
        }
        return Dec.fmtDecChecked(
                Num.roundDiv(HUNDRED.multiply(u.v).multiply(Dec.p10(scale)), one.add(u.v), rounding), scale);
    }

    /**
     * 原価 → 売価。kind 0 利益率: 売価 = 原価 ÷ (1 − 率)（率 100 以上は INVALID）。kind 1 値入率: 売価 = 原価 × (1 + 率)（率 −100 以下は INVALID）。
     * cost は 0 以上・10^15 未満、結果も 10^15 未満。
     *
     * @param cost 原価
     * @param kind 0 利益率・1 値入率
     * @param percent 率（%）
     * @param rounding 端数処理
     * @return 売価
     */
    public static long priceFromCost(long cost, int kind, String percent, int rounding) {
        try {
            return implPriceFromCost(cost, kind, percent, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_PRICE_FROM_COST, new Object[] {cost, kind, percent, rounding});
        }
    }

    private static long implPriceFromCost(long cost, int kind, String percent, int rounding) {
        Dec.checkEnum(kind, 2);
        Dec.checkEnum(rounding, 4);
        Num.checkLongArg(cost);
        Dec.Dv p = Dec.parseDec(percent);
        BigInteger one = HUNDRED.multiply(Dec.p10(p.frac));
        BigInteger c = BigInteger.valueOf(cost);
        if (c.signum() < 0) {
            throw HikariKitError.invalidMsg("原価が負です", AllocateErrorCodes.NEGATIVE_VALUE);
        }
        if (kind == 0 && p.v.compareTo(one) >= 0) {
            throw HikariKitError.invalidMsg("利益率が 100 以上です", AllocateErrorCodes.MARGIN_INVALID);
        }
        if (kind == 1 && one.add(p.v).signum() <= 0) {
            throw HikariKitError.invalidMsg("値入率が −100 以下です", AllocateErrorCodes.MARKUP_INVALID);
        }
        Dec.amountOk(c);
        BigInteger v;
        if (kind == 0) {
            v = Num.roundDiv(c.multiply(one), one.subtract(p.v), rounding);
        } else {
            v = Num.roundDiv(c.multiply(one.add(p.v)), one, rounding);
        }
        return Dec.amountOk(v).longValue();
    }
}
