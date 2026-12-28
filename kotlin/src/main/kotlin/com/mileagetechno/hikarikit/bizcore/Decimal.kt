package com.mileagetechno.hikarikit.bizcore

import java.math.BigInteger

/**
 * 小数の文字列（`12.345`・`-0.5`）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
 * 書き方は `-?[0-9]+(\.[0-9]+)?`（ASCII の数字だけ。`+`・`.5`・`5.`・指数・全角・桁区切りは不可）。
 */
object Decimal {
    /** 小数の読み取り結果（符号つきの整数と、小数点以下の桁数）。 */
    class Parts internal constructor(val value: BigInteger, val scale: Int)

    private fun isDigit(c: Char): Boolean = c in '0'..'9'

    /** pos: {符号の長さ, 整数部の終わり, 小数部の始まり（無ければ -1）} */
    private fun shapeOk(s: String?, pos: IntArray): Boolean {
        if (s == null) return false
        val i = if (s.startsWith("-")) 1 else 0
        var j = i
        while (j < s.length && isDigit(s[j])) j++
        if (j == i) return false
        pos[0] = i
        pos[1] = j
        if (j == s.length) {
            pos[2] = -1
            return true
        }
        if (s[j] != '.') return false
        val k = j + 1
        var e = k
        while (e < s.length && isDigit(s[e])) e++
        if (e == k || e != s.length) return false
        pos[2] = k
        return true
    }

    /** 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID@where。 */
    fun parseDecimalParts(s: String?, where: String?): Parts {
        val pos = IntArray(3)
        if (!shapeOk(s, pos)) throw HikariKitError.invalid(where, "小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
        val str = s!!
        val ip = str.substring(pos[0], pos[1])
        val fp = if (pos[2] < 0) "" else str.substring(pos[2])
        val v = BigInteger(ip + fp)
        return Parts(if (pos[0] == 1) v.negate() else v, fp.length)
    }

    /**
     * 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
     * 整数部（先頭の 0 を除く）が maxIntDigits（null なら無制限）桁を超えるときは !INVALID@where。
     */
    fun parseDecimalBig(s: String?, scale: Int, allowNeg: Boolean, where: String?, maxIntDigits: Int?): BigInteger {
        val pos = IntArray(3)
        if (!shapeOk(s, pos) || (pos[0] == 1 && !allowNeg)) throw HikariKitError.invalid(where, "小数ではありません", BizcoreErrorCodes.NOT_DECIMAL)
        val str = s!!
        val ip = str.substring(pos[0], pos[1])
        val fp = if (pos[2] < 0) "" else str.substring(pos[2])
        if (fp.length > scale) throw HikariKitError.invalid(where, "小数点以下の桁が多すぎます", BizcoreErrorCodes.TOO_MANY_DECIMALS)
        if (maxIntDigits != null) {
            var z = 0
            while (z < ip.length && ip[z] == '0') z++
            if (ip.length - z > maxIntDigits) throw HikariKitError.invalid(where, "桁が多すぎます", BizcoreErrorCodes.TOO_MANY_INT_DIGITS)
        }
        val sb = StringBuilder(ip).append(fp)
        for (i in fp.length until scale) sb.append('0')
        val v = BigInteger(sb.toString())
        return if (pos[0] == 1) v.negate() else v
    }

    /**
     * 小数の文字列を 10^scale 倍の整数（64 ビット）にする。64 ビットに入らなければ !RANGE
     * （Python 版は整数に上限が無い。上限のある呼び出し側は [parseDecimalBig] を使って自分で確かめる）。
     */
    fun parseDecimal(s: String?, scale: Int, allowNeg: Boolean, where: String?, maxIntDigits: Int?): Long =
        Num.checkI64(parseDecimalBig(s, scale, allowNeg, where, maxIntDigits))

    fun parseDecimal(s: String?, scale: Int, allowNeg: Boolean, where: String?): Long = parseDecimal(s, scale, allowNeg, where, null)

    /** 10^scale 倍の整数 v を小数の文字列にする。trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。 */
    fun formatDecimal(v: BigInteger, scale: Int, trim: Boolean): String {
        val neg = v.signum() < 0
        val a = v.abs()
        val s: String
        if (scale <= 0) {
            s = a.toString()
        } else {
            val qr = a.divideAndRemainder(BigInteger.TEN.pow(scale))
            val f = StringBuilder(qr[1].toString())
            while (f.length < scale) f.insert(0, '0')
            var fs = f.toString()
            if (trim) {
                var e = fs.length
                while (e > 0 && fs[e - 1] == '0') e--
                fs = fs.substring(0, e)
            }
            s = qr[0].toString() + (if (fs.isEmpty()) "" else ".$fs")
        }
        return if (neg) "-$s" else s // neg は v < 0 のときだけなので、0 に符号は付かない
    }

    fun formatDecimal(v: BigInteger, scale: Int): String = formatDecimal(v, scale, false)

    fun formatDecimal(v: Long, scale: Int, trim: Boolean): String = formatDecimal(BigInteger.valueOf(v), scale, trim)

    fun formatDecimal(v: Long, scale: Int): String = formatDecimal(BigInteger.valueOf(v), scale, false)
}
