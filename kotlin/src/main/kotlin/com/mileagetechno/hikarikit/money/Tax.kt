package com.mileagetechno.hikarikit.money

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import java.util.TreeMap

/**
 * 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
 *
 * 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は [HikariKitMoneyException]。
 */
object Tax {
    /** 扱う金額の絶対値の上限（この値未満） */
    const val LIMIT: Long = 1_000_000_000_000_000L

    /** numerator / denominator を端数処理して整数にする（denominator は正） */
    fun round(numerator: Long, denominator: Long, mode: Rounding): Long {
        try {
            return roundImpl(numerator, denominator, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_ROUND, arrayOf<Any?>(numerator, denominator, mode.code))
        }
    }

    private fun roundImpl(numerator: Long, denominator: Long, mode: Rounding): Long {
        if (denominator <= 0) throw HikariKitMoneyException("割る数は正にしてください", MoneyErrorCodes.DENOMINATOR_NOT_POSITIVE)
        if (numerator == Long.MIN_VALUE) throw HikariKitMoneyException("範囲外です", ComErrorCodes.INT64_MIN)
        val a = Math.abs(numerator)
        val q = a / denominator
        val r = a % denominator
        // 端数処理は 4 つだけ。最後を else にして、あり得ない「どれでもない」の分岐を作らない
        val up = if (mode == Rounding.DOWN) {
            false
        } else if (mode == Rounding.UP) {
            r > 0
        } else if (mode == Rounding.HALF_UP) {
            r >= denominator - r // 2r >= d（桁あふれしない書き方）
        } else {
            r > denominator - r || (r == denominator - r && q % 2 == 1L) // HALF_EVEN
        }
        val v = if (up) q + 1 else q
        return if (numerator < 0) -v else v
    }

    /** 税抜金額の消費税（外税）。税込は net ＋ 戻り値 */
    fun taxOfNet(net: Long, rate: Int, mode: Rounding): Long {
        try {
            return taxOfNetImpl(net, rate, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_TAX_OF_NET, arrayOf<Any?>(net, rate, mode.code))
        }
    }

    private fun taxOfNetImpl(net: Long, rate: Int, mode: Rounding): Long {
        checkAmount(net)
        checkRate(rate)
        return round(net * rate, 100, mode)
    }

    /** 税抜 → 税込 */
    fun grossOfNet(net: Long, rate: Int, mode: Rounding): Long = try {
        grossOfNetImpl(net, rate, mode)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_GROSS_OF_NET, arrayOf<Any?>(net, rate, mode.code))
    }

    private fun grossOfNetImpl(net: Long, rate: Int, mode: Rounding): Long = net + taxOfNet(net, rate, mode)

    /** 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値 */
    fun taxInGross(gross: Long, rate: Int, mode: Rounding): Long {
        try {
            return taxInGrossImpl(gross, rate, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_TAX_IN_GROSS, arrayOf<Any?>(gross, rate, mode.code))
        }
    }

    private fun taxInGrossImpl(gross: Long, rate: Int, mode: Rounding): Long {
        checkAmount(gross)
        checkRate(rate)
        return round(gross * rate, 100L + rate, mode)
    }

    /** 税込 → 税抜 */
    fun netOfGross(gross: Long, rate: Int, mode: Rounding): Long = try {
        netOfGrossImpl(gross, rate, mode)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_NET_OF_GROSS, arrayOf<Any?>(gross, rate, mode.code))
    }

    private fun netOfGrossImpl(gross: Long, rate: Int, mode: Rounding): Long = gross - taxInGross(gross, rate, mode)

    /** 明細 1 行（税率と金額） */
    data class Line(val rate: Int, val amount: Long)

    /** 税率ごとの合計（net: 税抜の合計、tax: 消費税、gross: 税込の合計） */
    data class RateTotal(val rate: Int, val net: Long, val tax: Long, val gross: Long)

    /**
     * インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
     *
     * @param inclusive true なら明細の金額は税込、false なら税抜
     * @return 税率の大きい順の合計（10% → 8% → …）
     */
    fun invoice(lines: List<Line>, inclusive: Boolean, mode: Rounding): List<RateTotal> {
        try {
            return invoiceImpl(lines, inclusive, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_TAX_INVOICE, arrayOf<Any?>(lines, inclusive, mode.code))
        }
    }

    private fun invoiceImpl(lines: List<Line>, inclusive: Boolean, mode: Rounding): List<RateTotal> {
        val totals = TreeMap<Int, Long>(Comparator { a, b -> b.compareTo(a) })
        for (l in lines) {
            checkAmount(l.amount)
            checkRate(l.rate)
            totals[l.rate] = (totals[l.rate] ?: 0L) + l.amount // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
        }
        val out = ArrayList<RateTotal>()
        for ((rate, t) in totals) {
            if (inclusive) {
                val tax = taxInGross(t, rate, mode)
                out.add(RateTotal(rate, t - tax, tax, t))
            } else {
                val tax = taxOfNet(t, rate, mode)
                out.add(RateTotal(rate, t, tax, t + tax))
            }
        }
        return out
    }

    private fun checkAmount(a: Long) {
        if (a <= -LIMIT || a >= LIMIT) throw HikariKitMoneyException("金額が範囲外です（絶対値 1,000 兆円未満）", MoneyErrorCodes.AMOUNT_OUT_OF_RANGE)
    }

    private fun checkRate(rate: Int) {
        if (rate < 0 || rate > 100) throw HikariKitMoneyException("税率が範囲外です（0〜100）", MoneyErrorCodes.RATE_OUT_OF_RANGE)
    }
}
