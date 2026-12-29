package com.mileagetechno.hikarikit.allocate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** 単価・掛け率・値引き・利益率・値入率。金額は整数（円）。小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら RANGE）。 */
object Price {
    private val HUNDRED: BigInteger = BigInteger.valueOf(100)

    /**
     * 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| が 10^15 以上は RANGE。
     * rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
     */
    @JvmStatic
    fun lineTotal(unitPrice: String, quantity: String, rounding: Int): Long {
        try {
            return lineTotalImpl(unitPrice, quantity, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_LINE_TOTAL, arrayOf<Any?>(unitPrice, quantity, rounding))
        }
    }

    private fun lineTotalImpl(unitPrice: String, quantity: String, rounding: Int): Long {
        Dec.checkEnum(rounding, 4)
        val p = Dec.parseDec(unitPrice)
        val q = Dec.parseDec(quantity)
        return Dec.amountOk(Num.roundDiv(p.v.multiply(q.v), Dec.p10(p.frac + q.frac), rounding)).toLong()
    }

    /** 金額 × 掛け率（%の小数。7 掛けは 70）。rate は 0 以上（100 を超えてよい）、負は INVALID。金額・結果は 10^15 未満。 */
    @JvmStatic
    fun applyRate(amount: Long, rate: String, rounding: Int): Long {
        try {
            return applyRateImpl(amount, rate, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_APPLY_RATE, arrayOf<Any?>(amount, rate, rounding))
        }
    }

    private fun applyRateImpl(amount: Long, rate: String, rounding: Int): Long {
        Dec.checkEnum(rounding, 4)
        Num.checkLongArg(amount)
        val r = Dec.parseDec(rate)
        if (r.v.signum() < 0) throw HikariKitError.invalidMsg("掛け率が負です", AllocateErrorCodes.NEGATIVE_VALUE)
        val a = Dec.amountOk(BigInteger.valueOf(amount))
        return Dec.amountOk(Num.roundDiv(a.multiply(r.v), HUNDRED.multiply(Dec.p10(r.frac)), rounding)).toLong()
    }

    /**
     * 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
     * kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は INVALID。
     */
    @JvmStatic
    fun discount(amount: Long, kind: Int, value: String, rounding: Int): Long {
        try {
            return discountImpl(amount, kind, value, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_DISCOUNT, arrayOf<Any?>(amount, kind, value, rounding))
        }
    }

    private fun discountImpl(amount: Long, kind: Int, value: String, rounding: Int): Long {
        Dec.checkEnum(kind, 2)
        Dec.checkEnum(rounding, 4)
        Num.checkLongArg(amount)
        val v = Dec.parseDec(value)
        val a = BigInteger.valueOf(amount)
        if (a.signum() < 0 || v.v.signum() < 0) throw HikariKitError.invalidMsg("金額・値が負です", AllocateErrorCodes.NEGATIVE_VALUE)
        var d: BigInteger? = null
        if (kind == 0) {
            if (v.v > HUNDRED.multiply(Dec.p10(v.frac))) throw HikariKitError.invalidMsg("率が 100 を超えています", AllocateErrorCodes.DISCOUNT_RATE_OVER_100)
        } else {
            if (v.frac != 0 || v.v > a) throw HikariKitError.invalidMsg("値引きの額が不正です", AllocateErrorCodes.DISCOUNT_AMOUNT_INVALID)
            d = v.v
        }
        Dec.amountOk(a)
        val disc = d ?: Num.roundDiv(a.multiply(v.v), HUNDRED.multiply(Dec.p10(v.frac)), rounding)
        return a.subtract(disc).toLong()
    }

    /**
     * 利益率（%）→ 値入率（%）。値入率 = 利益率 ÷ (100 − 利益率) × 100。利益率 100 以上は INVALID（負は可）。
     * 結果は小数点以下 scale 桁（0〜9）の文字列。
     */
    @JvmStatic
    fun marginToMarkup(margin: String, scale: Int, rounding: Int): String {
        try {
            return marginToMarkupImpl(margin, scale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_MARGIN_TO_MARKUP, arrayOf<Any?>(margin, scale, rounding))
        }
    }

    private fun marginToMarkupImpl(margin: String, scale: Int, rounding: Int): String {
        Dec.checkEnum(rounding, 4)
        val m = Dec.parseDec(margin)
        val one = HUNDRED.multiply(Dec.p10(m.frac))
        if (scale < 0 || scale > 9 || m.v >= one) throw HikariKitError.invalidMsg("桁数・利益率が不正です", AllocateErrorCodes.MARGIN_INVALID)
        return Dec.fmtDecChecked(Num.roundDiv(HUNDRED.multiply(m.v).multiply(Dec.p10(scale)), one.subtract(m.v), rounding), scale)
    }

    /** 値入率（%）→ 利益率（%）。利益率 = 値入率 ÷ (100 + 値入率) × 100。値入率が −100 以下は INVALID。 */
    @JvmStatic
    fun markupToMargin(markup: String, scale: Int, rounding: Int): String {
        try {
            return markupToMarginImpl(markup, scale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_MARKUP_TO_MARGIN, arrayOf<Any?>(markup, scale, rounding))
        }
    }

    private fun markupToMarginImpl(markup: String, scale: Int, rounding: Int): String {
        Dec.checkEnum(rounding, 4)
        val u = Dec.parseDec(markup)
        val one = HUNDRED.multiply(Dec.p10(u.frac))
        if (scale < 0 || scale > 9 || one.add(u.v).signum() <= 0) throw HikariKitError.invalidMsg("桁数・値入率が不正です", AllocateErrorCodes.MARKUP_INVALID)
        return Dec.fmtDecChecked(Num.roundDiv(HUNDRED.multiply(u.v).multiply(Dec.p10(scale)), one.add(u.v), rounding), scale)
    }

    /**
     * 原価 → 売価。kind 0 利益率: 売価 = 原価 ÷ (1 − 率)（率 100 以上は INVALID）。kind 1 値入率: 売価 = 原価 × (1 + 率)（率 −100 以下は INVALID）。
     * cost は 0 以上・10^15 未満、結果も 10^15 未満。
     */
    @JvmStatic
    fun priceFromCost(cost: Long, kind: Int, percent: String, rounding: Int): Long {
        try {
            return priceFromCostImpl(cost, kind, percent, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_PRICE_PRICE_FROM_COST, arrayOf<Any?>(cost, kind, percent, rounding))
        }
    }

    private fun priceFromCostImpl(cost: Long, kind: Int, percent: String, rounding: Int): Long {
        Dec.checkEnum(kind, 2)
        Dec.checkEnum(rounding, 4)
        Num.checkLongArg(cost)
        val p = Dec.parseDec(percent)
        val one = HUNDRED.multiply(Dec.p10(p.frac))
        val c = BigInteger.valueOf(cost)
        if (c.signum() < 0) throw HikariKitError.invalidMsg("原価が負です", AllocateErrorCodes.NEGATIVE_VALUE)
        if (kind == 0 && p.v >= one) throw HikariKitError.invalidMsg("利益率が 100 以上です", AllocateErrorCodes.MARGIN_INVALID)
        if (kind == 1 && one.add(p.v).signum() <= 0) throw HikariKitError.invalidMsg("値入率が −100 以下です", AllocateErrorCodes.MARKUP_INVALID)
        Dec.amountOk(c)
        val v = if (kind == 0) Num.roundDiv(c.multiply(one), one.subtract(p.v), rounding) else Num.roundDiv(c.multiply(one.add(p.v)), one, rounding)
        return Dec.amountOk(v).toLong()
    }
}
