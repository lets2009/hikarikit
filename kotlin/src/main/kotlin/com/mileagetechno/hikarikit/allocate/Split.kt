package com.mileagetechno.hikarikit.allocate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.money.Rounding
import com.mileagetechno.hikarikit.money.Tax
import java.math.BigInteger

/** 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）。 */
object Split {
    private const val REMAINDER_MODES = 4

    /** 剰余の大きい順（同じなら添字の小さい順）に並べた添字。 */
    private fun byRemainder(idx: List<Int>, num: (Int) -> BigInteger, den: BigInteger): List<Int> =
        idx.sortedWith(
            Comparator { a, b ->
                val c = num(b).mod(den).compareTo(num(a).mod(den))
                if (c != 0) c else a.compareTo(b)
            },
        )

    private fun splitAbs(total: BigInteger, w: List<BigInteger>, mode: Int): List<BigInteger> {
        val s = Dec.sumBig(w)
        val n = w.size
        val pos = (0 until n).filter { w[it].signum() > 0 }
        val shares = Array<BigInteger>(n) { BigInteger.ZERO }
        var got = BigInteger.ZERO
        if (mode == 3) {
            for (i in 0 until n) {
                shares[i] = Num.roundDiv(total.multiply(w[i]), s, 1)
                got = got.add(shares[i])
            }
            val last = pos[pos.size - 1]
            shares[last] = shares[last].add(total.subtract(got))
            if (shares[last].signum() < 0) throw HikariKitError.range("調整した値が負になります", AllocateErrorCodes.ADJUSTED_NEGATIVE)
            return shares.toList()
        }
        for (i in 0 until n) {
            shares[i] = total.multiply(w[i]).divide(s)
            got = got.add(shares[i])
        }
        val rem = total.subtract(got)
        if (mode == 0) {
            val order = byRemainder(pos, { w[it].multiply(total) }, s)
            val k = rem.toInt()
            var j = 0
            while (j < k) { // 余りは 1 件あたり 1 未満なので、k は order の件数より小さい
                val i = order[j]
                shares[i] = shares[i].add(BigInteger.ONE)
                j++
            }
        } else if (mode == 1) {
            shares[pos[0]] = shares[pos[0]].add(rem)
        } else {
            val last = pos[pos.size - 1]
            shares[last] = shares[last].add(rem)
        }
        return shares.toList()
    }

    private fun toLongs(xs: List<BigInteger>): List<Long> = xs.map { it.longValueExact() }

    private fun byRatioBig(total: BigInteger, weights: List<BigInteger>, mode: Int): List<BigInteger> {
        Dec.checkEnum(mode, REMAINDER_MODES)
        val sum = Dec.sumBig(weights)
        val neg = weights.any { it.signum() < 0 }
        if (weights.isEmpty() || neg || sum.signum() == 0) throw HikariKitError.invalidMsg("重みが不正です", AllocateErrorCodes.WEIGHTS_INVALID)
        Dec.amountOk(total)
        if (sum >= Dec.AMOUNT_LIMIT) throw HikariKitError.range("重みの合計が範囲の外です", AllocateErrorCodes.SUM_OUT_OF_RANGE)
        val sh = splitAbs(total.abs(), weights, mode)
        return if (total.signum() < 0) sh.map { it.negate() } else sh
    }

    private fun bigs(xs: List<Long>): List<BigInteger> = xs.map { BigInteger.valueOf(it) }

    /**
     * total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
     * 重みが空・負・合計 0 は INVALID。|total| が 10^15 以上・重みの合計が 10^15 以上・要素 1000 超は RANGE（3 は調整が負になっても RANGE）。
     */
    @JvmStatic
    fun byRatio(total: Long, weights: List<Long>, remainder: Int): List<Long> {
        try {
            return byRatioImpl(total, weights, remainder)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_BY_RATIO, arrayOf<Any?>(total, weights, remainder))
        }
    }

    private fun byRatioImpl(total: Long, weights: List<Long>, remainder: Int): List<Long> {
        Dec.checkEnum(remainder, REMAINDER_MODES)
        Num.checkLongArg(total)
        Dec.checkLongs(weights)
        Dec.needItems(weights)
        return toLongs(byRatioBig(BigInteger.valueOf(total), bigs(weights), remainder))
    }

    /**
     * total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
     * n が 1 未満は INVALID、n が 1000 超・|total| が 10^15 以上は RANGE。負の total は符号を戻す。
     */
    @JvmStatic
    fun equal(total: Long, n: Int, remainder: Int): List<Long> {
        try {
            return equalImpl(total, n, remainder)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_EQUAL, arrayOf<Any?>(total, n, remainder))
        }
    }

    private fun equalImpl(total: Long, n: Int, remainder: Int): List<Long> {
        Dec.checkEnum(remainder, 4)
        Num.checkLongArg(total)
        if (n < 1) throw HikariKitError.invalidMsg("人数が 1 未満です", AllocateErrorCodes.PEOPLE_LESS_THAN_1)
        Dec.amountOk(BigInteger.valueOf(total))
        if (n > 1000) throw HikariKitError.range("人数が多すぎます", AllocateErrorCodes.PEOPLE_TOO_MANY)
        val a = Math.abs(total)
        val q = a / n
        val r = a % n
        val out = LongArray(n) { q }
        when (remainder) {
            0 -> for (i in 0 until r.toInt()) out[i] += 1L
            1 -> for (i in 0 until r.toInt()) out[n - 1 - i] += 1L
            2 -> out[0] += r
            else -> out[n - 1] += r
        }
        return out.map { if (total < 0) -it else it }
    }

    /**
     * 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
     * amounts は 0 以上の整数の一覧（空は INVALID）、0 ≤ discount ≤ 合計（外は INVALID）。合計が 0 なら全部 0。
     * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる（行の金額を超える分は次の行へ回す）・
     * 3 四捨五入して最後で調整（0 未満・行の金額超えは前の行へ順に回す）。範囲の上限（10^15 など）は見ない
     * （呼び出し側の関数が決める。tsuhan が使う内部 API）。
     */
    @JvmStatic
    fun discountShares(amounts: List<Long>, discount: Long, remainder: Int): List<Long> {
        Dec.checkEnum(remainder, REMAINDER_MODES)
        Dec.checkLongs(amounts)
        Num.checkLongArg(discount)
        if (amounts.isEmpty() || amounts.any { it < 0 } || discount < 0 || BigInteger.valueOf(discount) > Dec.sum(amounts)) {
            throw HikariKitError.invalidMsg("明細・値引きが不正です", AllocateErrorCodes.LINES_DISCOUNT_INVALID)
        }
        return toLongs(discountSharesBig(bigs(amounts), BigInteger.valueOf(discount), remainder))
    }

    /**
     * 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す。
     * 明細が空・負の金額・値引きが負・値引きが合計より大きいは INVALID。値引き 0 はそのまま返す。
     * 値引き・明細の合計が 10^15 以上・明細 1000 超は RANGE。
     */
    @JvmStatic
    fun discount(amounts: List<Long>, discount: Long, remainder: Int): List<Long> {
        try {
            return discountImpl(amounts, discount, remainder)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_DISCOUNT, arrayOf<Any?>(amounts, discount, remainder))
        }
    }

    private fun discountImpl(amounts: List<Long>, discount: Long, remainder: Int): List<Long> {
        Dec.checkEnum(remainder, REMAINDER_MODES)
        Dec.checkLongs(amounts)
        Num.checkLongArg(discount)
        Dec.needItems(amounts)
        val total = Dec.sum(amounts)
        if (amounts.isEmpty() || amounts.any { it < 0 } || discount < 0 || BigInteger.valueOf(discount) > total) {
            throw HikariKitError.invalidMsg("明細・値引きが不正です", AllocateErrorCodes.LINES_DISCOUNT_INVALID)
        }
        if (discount == 0L) return ArrayList(amounts)
        val d = BigInteger.valueOf(discount)
        Dec.amountOk(d)
        if (total >= Dec.AMOUNT_LIMIT) throw HikariKitError.range("明細の合計が範囲の外です", AllocateErrorCodes.SUM_OUT_OF_RANGE)
        val sh = discountSharesBig(bigs(amounts), d, remainder)
        return amounts.indices.map { amounts[it] - sh[it].longValueExact() }
    }

    /**
     * 税抜の合計に 1 回だけ消費税を計算し（money の Tax.taxOfNet）、その税を明細の税抜金額の比で配る。
     * 行は {税抜, 消費税, 税込}（文字列）。税率 0〜100 以外・明細が空・負の金額は INVALID、合計が 10^15 以上は RANGE。合計 0 なら全行 0。
     */
    @JvmStatic
    fun taxToLines(nets: List<Long>, rate: Int, rounding: Int, remainder: Int): List<List<String>> {
        try {
            return taxToLinesImpl(nets, rate, rounding, remainder)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AllocateErrorCodes.LOOK_SPLIT_TAX_TO_LINES, arrayOf<Any?>(nets, rate, rounding, remainder))
        }
    }

    private fun taxToLinesImpl(nets: List<Long>, rate: Int, rounding: Int, remainder: Int): List<List<String>> {
        Dec.checkEnum(rounding, 4)
        Dec.checkEnum(remainder, REMAINDER_MODES)
        Dec.checkLongs(nets)
        Dec.needItems(nets)
        if (nets.isEmpty() || nets.any { it < 0 } || rate < 0 || rate > 100) throw HikariKitError.invalidMsg("明細・税率が不正です", AllocateErrorCodes.LINES_TAX_INVALID)
        val total = Dec.sum(nets)
        Dec.amountOk(total)
        val tax = Tax.taxOfNet(total.toLong(), rate, Rounding.ofCode(rounding))
        val sh = if (total.signum() > 0) byRatioBig(BigInteger.valueOf(tax), bigs(nets), remainder) else nets.map { BigInteger.ZERO }
        return nets.indices.map { i ->
            val n = BigInteger.valueOf(nets[i])
            listOf(n.toString(), sh[i].toString(), n.add(sh[i]).toString())
        }
    }

    private fun discountSharesBig(amounts: List<BigInteger>, disc: BigInteger, mode: Int): List<BigInteger> {
        val n = amounts.size
        val total = Dec.sumBig(amounts)
        val sh = Array<BigInteger>(n) { BigInteger.ZERO }
        if (disc.signum() == 0 || total.signum() == 0) return sh.toList()
        if (mode == 3) {
            var got = BigInteger.ZERO
            for (i in 0 until n) {
                sh[i] = Num.roundDiv(disc.multiply(amounts[i]), total, 1)
                got = got.add(sh[i])
            }
            var carry = disc.subtract(got)
            for (i in n - 1 downTo 0) {
                val v = sh[i].add(carry)
                val c = v.max(BigInteger.ZERO).min(amounts[i])
                sh[i] = c
                carry = v.subtract(c)
            }
            return sh.toList()
        }
        var got = BigInteger.ZERO
        for (i in 0 until n) {
            sh[i] = disc.multiply(amounts[i]).divide(total)
            got = got.add(sh[i])
        }
        var rem = disc.subtract(got)
        if (mode == 0) {
            val order = byRemainder((0 until n).filter { amounts[it].signum() > 0 }, { disc.multiply(amounts[it]) }, total)
            val k = rem.toInt()
            var j = 0
            while (j < k) { // 余りは 1 件あたり 1 未満なので、k は order の件数より小さい
                val i = order[j]
                sh[i] = sh[i].add(BigInteger.ONE)
                j++
            }
        } else {
            for (step in 0 until n) {
                val i = if (mode == 1) step else n - 1 - step
                val take = rem.min(amounts[i].subtract(sh[i]))
                sh[i] = sh[i].add(take)
                rem = rem.subtract(take)
            }
        }
        return sh.toList()
    }
}
