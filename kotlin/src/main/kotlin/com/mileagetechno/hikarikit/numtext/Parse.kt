package com.mileagetechno.hikarikit.numtext

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.bizcore.Table
import java.math.BigInteger
import java.util.regex.Pattern

/** 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする。 */
object Parse {
    private const val TEXT_MAX = 100
    private const val RUN_INT_MAX = 18
    private const val RUN_FRAC_AMOUNT = 6
    private const val RUN_FRAC_FIXED = 18
    private val NUM: Pattern = Pattern.compile("(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\\.[0-9]+)?")
    private const val NEG_MARKS = "-▲△"
    private const val SIGNS = "-+▲△"
    private val K: BigInteger = BigInteger.TEN.pow(RUN_FRAC_AMOUNT)

    private fun isSpace(c: Char): Boolean = c == ' ' || c == '　'

    private fun strip(t: String, left: Boolean, right: Boolean): String {
        var s = 0
        var e = t.length
        while (left && s < e && isSpace(t[s])) s++
        while (right && e > s && isSpace(t[e - 1])) e--
        return t.substring(s, e)
    }

    private fun toHalf(s: String): String = Table.fullwidthAsciiToHalf(s).replace('−', '-').replace('￥', '¥')

    /** 符号・かっこ・通貨記号・円 を取り除いた本体と、負かどうか。読めなければ PARSE。 */
    private fun stripWrappers(text: String): Pair<String, Boolean> {
        if (text.codePointCount(0, text.length) > TEXT_MAX) throw HikariKitError.parse("文字列が長すぎます", null, NumtextErrorCodes.TEXT_TOO_LONG)
        var t = strip(toHalf(text), true, true)
        var signCount = 0
        var first = 0.toChar()
        if (t.length >= 2 && t.startsWith("(") && t.endsWith(")")) {
            signCount++
            first = '('
            t = strip(t.substring(1, t.length - 1), true, true)
        }
        if (t.isNotEmpty() && SIGNS.indexOf(t[0]) >= 0) {
            if (signCount == 0) first = t[0]
            signCount++
            t = strip(t.substring(1), true, false)
        }
        var cur = false
        if (t.startsWith("¥")) {
            cur = true
            t = strip(t.substring(1), true, false)
        }
        if (t.isNotEmpty() && SIGNS.indexOf(t[0]) >= 0) {
            if (signCount == 0) first = t[0]
            signCount++
            t = strip(t.substring(1), true, false)
        }
        if (t.endsWith("円")) {
            if (cur) throw HikariKitError.parse("¥ と 円 が両方あります", null, NumtextErrorCodes.CURRENCY_MARK_CONFLICT)
            t = strip(t.substring(0, t.length - 1), false, true)
        }
        if (signCount > 1) throw HikariKitError.parse("符号が 2 つあります", null, NumtextErrorCodes.TOO_MANY_SIGNS)
        val neg = signCount == 1 && (first == '(' || NEG_MARKS.indexOf(first) >= 0)
        return t to neg
    }

    /** 数字の並び → (整数部と小数部をつなげた整数, 小数部の桁数)。桁数の上限超過は null（あとで RANGE）。 */
    private fun numValue(matched: String, fracMax: Int): Pair<BigInteger, Int>? {
        val s = matched.replace(",", "")
        val dot = s.indexOf('.')
        val ip = if (dot < 0) s else s.substring(0, dot)
        val fp = if (dot < 0) "" else s.substring(dot + 1)
        if (ip.length > RUN_INT_MAX || fp.length > fracMax) return null
        return BigInteger(ip + fp) to fp.length
    }

    /**
     * 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ PARSE、scale が 0〜9 の外は INVALID、
     * 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は RANGE。例: `¥1,234.567`・scale 2・四捨五入 → 123457。
     */
    @JvmStatic
    fun fixed(text: String, scale: Int, rounding: Int): Long {
        try {
            return fixedImpl(text, scale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_PARSE_FIXED, arrayOf<Any?>(text, scale, rounding))
        }
    }

    private fun fixedImpl(text: String, scale: Int, rounding: Int): Long {
        Check.mode(rounding)
        if (scale < 0 || scale > 9) throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS)
        val (body, neg) = stripWrappers(text)
        val m = NUM.matcher(body)
        if (!m.matches()) throw HikariKitError.parse("数字として読めません", null, NumtextErrorCodes.NOT_A_NUMBER)
        val uf = numValue(m.group(), RUN_FRAC_FIXED) ?: throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS)
        val v = Num.roundDiv(uf.first.multiply(Num.pow10(scale)), Num.pow10(uf.second), rounding)
        if (v >= Check.FIXED_LIMIT) throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return if (neg) v.negate().toLong() else v.toLong()
    }

    private fun smallOrder(c: Char): Int = when (c) {
        '千' -> 3
        '百' -> 2
        '十' -> 1
        else -> -1
    }

    private fun bigOrder(c: Char): Int = when (c) {
        '兆' -> 3
        '億' -> 2
        '万' -> 1
        else -> -1
    }

    /**
     * 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
     * 読めなければ PARSE。10^15 以上・桁数の上限超過は RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
     * 途中の値は BigInteger で持つ（128 ビットを超えうる）。
     */
    @JvmStatic
    fun amount(text: String, rounding: Int): Long {
        try {
            return amountImpl(text, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_PARSE_AMOUNT, arrayOf<Any?>(text, rounding))
        }
    }

    private fun amountImpl(text: String, rounding: Int): Long {
        Check.mode(rounding)
        val (body, neg) = stripWrappers(text)
        if (body.isEmpty()) throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER)
        var overflow = false
        val n = body.length
        var pos = 0
        var lastBig = 4
        var total = BigInteger.ZERO
        val m = NUM.matcher(body)
        while (true) {
            var sec = BigInteger.ZERO
            var lastSmall = 4
            var anyTerm = false
            while (true) {
                var num: BigInteger? = null
                m.region(pos, n)
                if (m.lookingAt()) {
                    val uf = numValue(m.group(), RUN_FRAC_AMOUNT)
                    if (uf == null) overflow = true
                    val (u, f) = uf ?: (BigInteger.ZERO to 0)
                    num = u.multiply(Num.pow10(RUN_FRAC_AMOUNT - f))
                    pos = m.end()
                }
                if (pos < n && smallOrder(body[pos]) > 0) {
                    val o = smallOrder(body[pos])
                    if (o >= lastSmall) throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER)
                    sec = sec.add((num ?: K).multiply(Num.pow10(o)))
                    lastSmall = o
                    pos++
                    anyTerm = true
                    continue
                }
                if (num != null) {
                    sec = sec.add(num)
                    anyTerm = true
                }
                break
            }
            if (!anyTerm) throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER)
            if (pos < n && bigOrder(body[pos]) > 0) {
                val o = bigOrder(body[pos])
                if (o >= lastBig) throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER)
                total = total.add(sec.multiply(Num.pow10(4 * o)))
                lastBig = o
                pos++
                if (pos == n) break
                continue
            }
            total = total.add(sec)
            if (pos != n) throw HikariKitError.parse("読めない文字があります", null, NumtextErrorCodes.NOT_A_NUMBER)
            break
        }
        if (overflow) throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS)
        val v = Num.roundDiv(total, K, rounding)
        if (v >= Check.AMOUNT_LIMIT) throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return if (neg) v.negate().toLong() else v.toLong()
    }
}
