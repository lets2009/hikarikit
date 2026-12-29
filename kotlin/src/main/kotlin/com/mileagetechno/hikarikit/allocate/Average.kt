package com.mileagetechno.hikarikit.allocate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.Decimal
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** 加重平均・移動平均法・総平均法。 */
object Average {
    private const val QTY_SCALE = 3

    /** 受払の 1 行（種類・数量×1000・金額）。 */
    private class Row(val isIn: Boolean, val q: BigInteger, val a: BigInteger)

    private fun qty(cell: String): BigInteger {
        val d = Dec.parseDec(cell)
        if (d.frac > QTY_SCALE) throw HikariKitError.invalidMsg("数量は小数点以下 3 桁までです", AllocateErrorCodes.QTY_TOO_MANY_DECIMALS)
        val q = d.v.multiply(Dec.p10(QTY_SCALE - d.frac))
        if (q.signum() < 0) throw HikariKitError.invalidMsg("数量が負です", AllocateErrorCodes.NEGATIVE_VALUE)
        return q
    }

    private fun amt(cell: String): BigInteger {
        val d = Dec.parseDec(cell)
        if (d.frac != 0 || d.v.signum() < 0) throw HikariKitError.invalidMsg("金額は 0 以上の整数です", AllocateErrorCodes.AMOUNT_NOT_NONNEG_INTEGER)
        return d.v
    }

    private fun rows(rows: List<List<String>>, onlyIn: Boolean): List<Row> {
        if (rows.isEmpty()) throw HikariKitError.invalidMsg("表が空です", AllocateErrorCodes.TABLE_EMPTY)
        return rows.map { r ->
            if (r.size == 3 && r[0] == "I") {
                val q = qty(r[1])
                val a = amt(r[2])
                if (q.signum() <= 0) throw HikariKitError.invalidMsg("数量が 0 以下です", AllocateErrorCodes.QTY_NOT_POSITIVE)
                Row(true, q, a)
            } else if (r.size == 2 && r[0] == "O" && !onlyIn) {
                val q = qty(r[1])
                if (q.signum() <= 0) throw HikariKitError.invalidMsg("数量が 0 以下です", AllocateErrorCodes.QTY_NOT_POSITIVE)
                Row(false, q, BigInteger.ZERO)
            } else {
                throw HikariKitError.invalidMsg("受払の行の形が不正です", AllocateErrorCodes.BAD_LEDGER_ROW)
            }
        }
    }

    private fun price(a: BigInteger, q: BigInteger, ps: Int, mode: Int): BigInteger =
        if (q.signum() > 0) Num.roundDiv(a.multiply(Dec.p10(ps + QTY_SCALE)), q, mode) else BigInteger.ZERO

    private fun pay(qOut: BigInteger, qAll: BigInteger, aAll: BigInteger, price: BigInteger, ps: Int, mode: Int): BigInteger {
        if (qOut == qAll) return aAll
        return aAll.min(Num.roundDiv(qOut.multiply(price), Dec.p10(ps + QTY_SCALE), mode))
    }

    /**
     * Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
     * 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は RANGE）。
     * 途中の最大は約 10^45 なので BigInteger で計算する。
     */
    @JvmStatic
    fun weighted(prices: List<String>, quantities: List<String>, scale: Int, rounding: Int): String {
        try {
            return weightedImpl(prices, quantities, scale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_WEIGHTED, arrayOf<Any?>(prices, quantities, scale, rounding))
        }
    }

    private fun weightedImpl(prices: List<String>, quantities: List<String>, scale: Int, rounding: Int): String {
        Dec.checkEnum(rounding, 4)
        val pr = Dec.parseDecList(prices, 12, 6)
        val qs = Dec.parseDecList(quantities, 12, 6)
        if (pr.isEmpty() || pr.size != qs.size || scale < 0 || scale > 6) throw HikariKitError.invalidMsg("件数・桁数が不正です", AllocateErrorCodes.WEIGHTED_ARGS_INVALID)
        if (pr.any { it.v.signum() < 0 }) throw HikariKitError.invalidMsg("負の単価・数量です", AllocateErrorCodes.NEGATIVE_VALUE)
        if (qs.any { it.v.signum() < 0 }) throw HikariKitError.invalidMsg("負の単価・数量です", AllocateErrorCodes.NEGATIVE_VALUE)
        var sp = 0
        for (x in pr) sp = maxOf(sp, x.frac)
        var sq = 0
        for (x in qs) sq = maxOf(sq, x.frac)
        var sumQ = BigInteger.ZERO
        var num = BigInteger.ZERO
        for (i in pr.indices) {
            val p = pr[i].v.multiply(Dec.p10(sp - pr[i].frac))
            val q = qs[i].v.multiply(Dec.p10(sq - qs[i].frac))
            sumQ = sumQ.add(q)
            num = num.add(p.multiply(q))
        }
        if (sumQ.signum() == 0) throw HikariKitError.invalidMsg("数量の合計が 0 です", AllocateErrorCodes.QTY_TOTAL_ZERO)
        return Dec.fmtDecChecked(Num.roundDiv(num.multiply(Dec.p10(scale)), sumQ.multiply(Dec.p10(sp)), rounding), scale)
    }

    /**
     * 移動平均法の在庫の推移。rows は {"I", 数量, 受入金額}（受入）と {"O", 数量}（払出）の表。
     * 結果の各行は {在庫数量, 在庫金額, 平均単価, 払出金額}（文字列）。在庫数量・在庫金額が 10^15 以上は RANGE。
     */
    @JvmStatic
    fun moving(rows: List<List<String>>, priceScale: Int, rounding: Int): List<List<String>> {
        try {
            return movingImpl(rows, priceScale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_MOVING, arrayOf<Any?>(rows, priceScale, rounding))
        }
    }

    private fun movingImpl(rows: List<List<String>>, priceScale: Int, rounding: Int): List<List<String>> {
        Dec.checkEnum(rounding, 4)
        Dec.needItems(rows)
        val ps = priceScale
        if (ps < 0 || ps > 6) throw HikariKitError.invalidMsg("平均単価の桁数が不正です", AllocateErrorCodes.PRICE_SCALE_OUT_OF_RANGE)
        val rs = rows(rows, false)
        var q = BigInteger.ZERO
        var a = BigInteger.ZERO
        var price = BigInteger.ZERO
        val out = ArrayList<List<String>>()
        for (r in rs) {
            var pay = BigInteger.ZERO
            if (r.isIn) {
                q = q.add(r.q)
                a = a.add(r.a)
                price = price(a, q, ps, rounding)
            } else {
                if (r.q > q) throw HikariKitError.invalidMsg("在庫より多い払出です", AllocateErrorCodes.ISSUE_MORE_THAN_STOCK)
                pay = pay(r.q, q, a, price, ps, rounding)
                q = q.subtract(r.q)
                a = a.subtract(pay)
                if (q.signum() == 0) price = BigInteger.ZERO
            }
            if (q >= Dec.AMOUNT_LIMIT || a >= Dec.AMOUNT_LIMIT || price >= Dec.FIXED_LIMIT) throw HikariKitError.range("在庫が範囲の外です", AllocateErrorCodes.STOCK_OUT_OF_RANGE)
            out.add(listOf(Decimal.formatDecimal(q, QTY_SCALE), a.toString(), Decimal.formatDecimal(price, ps), pay.toString()))
        }
        return out
    }

    /** 総平均法。rows は {"I", 数量, 金額} の表（期首の繰越も I）。結果は {平均単価, 払出金額, 期末数量, 期末金額}（文字列）。 */
    @JvmStatic
    fun total(rows: List<List<String>>, issueQty: String, priceScale: Int, rounding: Int): List<String> {
        try {
            return totalImpl(rows, issueQty, priceScale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_AVERAGE_TOTAL, arrayOf<Any?>(rows, issueQty, priceScale, rounding))
        }
    }

    private fun totalImpl(rows: List<List<String>>, issueQty: String, priceScale: Int, rounding: Int): List<String> {
        Dec.checkEnum(rounding, 4)
        Dec.needItems(rows)
        val iqv = Dec.parseDec(issueQty)
        val ps = priceScale
        if (ps < 0 || ps > 6) throw HikariKitError.invalidMsg("平均単価の桁数が不正です", AllocateErrorCodes.PRICE_SCALE_OUT_OF_RANGE)
        val rs = rows(rows, true)
        if (iqv.frac > QTY_SCALE || iqv.v.signum() < 0) throw HikariKitError.invalidMsg("払出数量が不正です", AllocateErrorCodes.ISSUE_QTY_INVALID)
        val iq = iqv.v.multiply(Dec.p10(QTY_SCALE - iqv.frac))
        var q = BigInteger.ZERO
        var a = BigInteger.ZERO
        for (r in rs) {
            q = q.add(r.q)
            a = a.add(r.a)
        }
        if (iq > q) throw HikariKitError.invalidMsg("払出数量が在庫より多いです", AllocateErrorCodes.ISSUE_MORE_THAN_STOCK)
        if (q >= Dec.AMOUNT_LIMIT || a >= Dec.AMOUNT_LIMIT) throw HikariKitError.range("在庫が範囲の外です", AllocateErrorCodes.STOCK_OUT_OF_RANGE)
        val price = price(a, q, ps, rounding)
        val pay = if (iq.signum() > 0) pay(iq, q, a, price, ps, rounding) else BigInteger.ZERO
        return listOf(Dec.fmtDecChecked(price, ps), pay.toString(), Decimal.formatDecimal(q.subtract(iq), QTY_SCALE), a.subtract(pay).toString())
    }
}
