package com.mileagetechno.hikarikit.allocate

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.Decimal
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。公開しない。 */
internal object Dec {
    /** 金額（円）の絶対値はこの値未満。 */
    val AMOUNT_LIMIT: BigInteger = BigInteger.TEN.pow(15)

    /** 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満。 */
    val FIXED_LIMIT: BigInteger = BigInteger.TEN.pow(18)

    /** 一覧・表の行数の上限。 */
    const val LIST_MAX = 1000

    /** 小数の文字列を読んだ結果（符号つきの整数と、小数点以下の桁数）。 */
    class Dv(val v: BigInteger, val frac: Int)

    fun p10(k: Int): BigInteger = Num.pow10(k)

    /** 列挙の番号（0〜n−1）。外は INVALID。 */
    fun checkEnum(v: Int, n: Int) {
        if (v < 0 || v >= n) throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    /** long の一覧の要素の −2^63 は INVALID。 */
    fun checkLongs(xs: List<Long>) {
        for (x in xs) Num.checkLongArg(x)
    }

    /** 一覧・表の件数の上限（1000）。超えたら RANGE。 */
    fun needItems(xs: List<*>) {
        if (xs.size > LIST_MAX) throw HikariKitError.range("件数が多すぎます（$LIST_MAX 件まで）", BizcoreErrorCodes.TOO_MANY_ITEMS)
    }

    /** 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは INVALID、桁数（先頭の 0 も数える）の上限超過は RANGE。 */
    fun parseDec(s: String, maxDigits: Int = 18, maxFrac: Int = 9): Dv {
        val p = Decimal.parseDecimalParts(s, null)
        val digits = s.length - (if (s.startsWith("-")) 1 else 0) - (if (s.indexOf('.') >= 0) 1 else 0)
        if (p.scale > maxFrac || digits > maxDigits) throw HikariKitError.range("桁数が多すぎます", BizcoreErrorCodes.DECIMAL_TOO_LONG)
        return Dv(p.value, p.scale)
    }

    fun parseDecList(items: List<String>, maxDigits: Int, maxFrac: Int): List<Dv> {
        needItems(items)
        return items.map { parseDec(it, maxDigits, maxFrac) }
    }

    /** 金額（円）の絶対値が 10^15 未満か。外は RANGE。 */
    fun amountOk(a: BigInteger): BigInteger {
        if (a.abs() >= AMOUNT_LIMIT) throw HikariKitError.range("金額が範囲の外です", AllocateErrorCodes.AMOUNT_OUT_OF_RANGE)
        return a
    }

    /** 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は RANGE）。 */
    fun fmtDecChecked(u: BigInteger, scale: Int): String {
        if (u.abs() >= FIXED_LIMIT) throw HikariKitError.range("結果が範囲の外です", AllocateErrorCodes.RESULT_OUT_OF_RANGE)
        return Decimal.formatDecimal(u, scale)
    }

    fun sum(xs: List<Long>): BigInteger {
        var s = BigInteger.ZERO
        for (x in xs) s = s.add(BigInteger.valueOf(x))
        return s
    }

    fun sumBig(xs: List<BigInteger>): BigInteger {
        var s = BigInteger.ZERO
        for (x in xs) s = s.add(x)
        return s
    }
}
