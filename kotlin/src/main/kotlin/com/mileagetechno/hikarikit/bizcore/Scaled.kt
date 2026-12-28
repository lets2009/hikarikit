package com.mileagetechno.hikarikit.bizcore

import java.math.BigInteger

/**
 * 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
 *
 * 小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
 * 途中の計算は 64 ビットを超えてよい（[BigInteger]）。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
 * 答えと範囲だけを [ck] で確かめる。
 */
object Scaled {
    @JvmField
    val I64: BigInteger = Num.I64

    /** 一覧の長さ・表の行数の上限 */
    const val N_MAX = 100000

    /** 小数 1 つの数字の個数の上限 */
    const val DIG_TOTAL = 15

    /** 小数点以下の桁数の上限 */
    const val DIG_FRAC = 9

    /** 共通の桁数にそろえた値の絶対値の上限（これ未満） */
    @JvmField
    val SCALED_MAX: BigInteger = BigInteger.TEN.pow(15)

    /** 小数 1 つ（整数 m ＋ 小数点以下の桁数 sc）。 */
    class Dec(@JvmField val m: BigInteger, @JvmField val sc: Int)

    /** 共通の桁数にそろえた小数の一覧。 */
    class DList(@JvmField val xs: List<BigInteger>, @JvmField val s: Int)

    /** 答えの確かめ。|x| が 2^63−1 を超えたら RANGE（途中の値には使わない）。x を返す。 */
    @JvmStatic
    fun ck(x: BigInteger): BigInteger = Num.checkBig(x)

    private fun isDigit(c: Char): Boolean = c in '0'..'9'

    /** 小数の文字列 → (整数, 桁数)。形の誤りは INVALID、数字が 15 個・小数が 9 桁を超えれば RANGE。 */
    @JvmStatic
    fun parseDec(s: String?): Dec {
        if (s == null) throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
        var i = 0
        var neg = false
        if (i < s.length && s[i] == '-') {
            neg = true
            i++
        }
        val st = i
        while (i < s.length && isDigit(s[i])) i++
        if (i == st) throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
        val ip = s.substring(st, i)
        var fp = ""
        if (i < s.length) {
            if (s[i] != '.') throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
            i++
            val fs = i
            while (i < s.length && isDigit(s[i])) i++
            if (i == fs || i != s.length) throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
            fp = s.substring(fs, i)
        }
        if (ip.length + fp.length > DIG_TOTAL || fp.length > DIG_FRAC) throw HikariKitError.range("小数の桁が多すぎます", BizcoreErrorCodes.DECIMAL_TOO_LONG)
        val v = BigInteger(ip + fp)
        return Dec(if (neg) v.negate() else v, fp.length)
    }

    /** spec の小数 → (整数, 桁数)。形・桁数の誤りは INVALID@名前。 */
    @JvmStatic
    fun sDec(spec: Map<String, String>, name: String): Dec {
        try {
            return parseDec(spec[name])
        } catch (e: HikariKitError) {
            throw HikariKitError.invalid(name, "小数の指定が不正です", BizcoreErrorCodes.BAD_DECIMAL_SPEC)
        }
    }

    /** 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら RANGE。 */
    @JvmStatic
    fun rescale(m: BigInteger, sc: Int, s: Int): BigInteger {
        val x = m.multiply(BigInteger.TEN.pow(s - sc))
        if (x.abs() >= SCALED_MAX) throw HikariKitError.range("値が大きすぎます", BizcoreErrorCodes.VALUE_TOO_LARGE)
        return x
    }

    /** 小数の文字列の一覧 → 共通の桁数にそろえた整数の一覧。空の一覧は ([], 0)。件数が nmax を超えれば RANGE。 */
    @JvmStatic
    fun parseDlist(items: List<String>, nmax: Int = N_MAX): DList {
        if (items.isEmpty()) return DList(ArrayList(), 0)
        val ps = items.map { parseDec(it) }
        if (ps.size > nmax) throw HikariKitError.range("件数が多すぎます", BizcoreErrorCodes.TOO_MANY_ITEMS)
        var s = 0
        for (p in ps) s = maxOf(s, p.sc)
        return DList(ps.map { rescale(it.m, it.sc, s) }, s)
    }

    /** 桁数 S の整数の一覧を桁数 S2（>= S）にそろえる。 */
    @JvmStatic
    fun realign(xs: List<BigInteger>, s: Int, s2: Int): List<BigInteger> = xs.map { rescale(it, s, s2) }

    /** 一覧の件数を確かめる（nmax を超えたら RANGE）。 */
    @JvmStatic
    fun <T> needList(items: List<T>, nmax: Int = N_MAX): List<T> {
        if (items.size > nmax) throw HikariKitError.range("件数が多すぎます", BizcoreErrorCodes.TOO_MANY_ITEMS)
        return items
    }

    /** 表の行数を確かめる（nmax を超えたら RANGE）。 */
    @JvmStatic
    fun <T> needRows(rows: List<T>, nmax: Int = N_MAX): List<T> {
        if (rows.size > nmax) throw HikariKitError.range("行が多すぎます", BizcoreErrorCodes.TOO_MANY_ROWS)
        return rows
    }

    /** (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）。 */
    @JvmStatic
    fun fmtDec(m: BigInteger, sc: Int): String {
        val neg = m.signum() < 0
        val a = if (neg) m.negate() else m
        var body = a.toString()
        if (sc > 0) {
            body = body.padStart(sc + 1, '0')
            body = body.substring(0, body.length - sc) + "." + body.substring(body.length - sc)
        }
        return if (neg) "-$body" else body // neg は m < 0 のときだけなので、0 に符号は付かない
    }

    /** 答えの書き出し。|m| が 2^63−1 を超えたら RANGE。 */
    @JvmStatic
    fun fmtAns(m: BigInteger, sc: Int): String = fmtDec(ck(m), sc)

    /** 端数処理の番号 0〜3（外は INVALID）。 */
    @JvmStatic
    fun pMode(mode: Int): Int = Num.checkRoundMode(mode, false)

    /** 小数点以下の桁数 0〜9（外は INVALID）。 */
    @JvmStatic
    fun pDigits(d: Int): Int {
        if (d < 0 || d > DIG_FRAC) throw HikariKitError.invalidMsg("桁数が 0〜9 ではありません", BizcoreErrorCodes.BAD_DIGITS)
        return d
    }

    /** num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）。 */
    @JvmStatic
    fun divRoundNock(num: BigInteger, den: BigInteger, e: Int, mode: Int): BigInteger =
        if (e >= 0) Num.roundDiv(num.multiply(BigInteger.TEN.pow(e)), den, mode)
        else Num.roundDiv(num, den.multiply(BigInteger.TEN.pow(-e)), mode)

    /** num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ RANGE。 */
    @JvmStatic
    fun divRound(num: BigInteger, den: BigInteger, e: Int, mode: Int): BigInteger = ck(divRoundNock(num, den, e, mode))

    /** 値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。 */
    @JvmStatic
    fun scaledDiv(num: BigInteger, den: BigInteger, sFrom: Int, d: Int, mode: Int): BigInteger = divRound(num, den, d - sFrom, mode)

    /**
     * sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。浮動小数点を使わず、整数の平方根で正確に。
     * 答えが 64 ビットに入らなければ RANGE。
     */
    @JvmStatic
    fun sqrtRatioRound(w: BigInteger, d: BigInteger, e: Int, mode: Int): BigInteger {
        val x = w.multiply(BigInteger.TEN.pow(2 * e))
        val r = Num.isqrt(x.divide(d))
        if (mode == 0) return ck(r)
        val exact = r.multiply(r).multiply(d) == x
        if (mode == 2) return ck(if (exact) r else r.add(BigInteger.ONE))
        val lhs = x.multiply(BigInteger.valueOf(4))
        val t = r.multiply(BigInteger.valueOf(2)).add(BigInteger.ONE)
        val rhs = d.multiply(t).multiply(t)
        val c = lhs.compareTo(rhs)
        val up = if (mode == 1) c >= 0 else (c > 0 || (c == 0 && r.testBit(0)))
        return ck(if (up) r.add(BigInteger.ONE) else r)
    }

    /** 10^k（k は 0〜18。外は RANGE）。 */
    @JvmStatic
    fun pow10(k: Int): BigInteger {
        if (k < 0 || k > 18) throw HikariKitError.range("桁が大きすぎます")
        return BigInteger.TEN.pow(k)
    }
}
