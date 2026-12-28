package com.mileagetechno.hikarikit.numtext

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import java.math.BigInteger

/** numtext の内部の部品（引数の確かめ・定数）。公開しない。 */
internal object Check {
    /** 金額（円）の絶対値はこの値未満（10^15）。 */
    val AMOUNT_LIMIT: BigInteger = BigInteger.TEN.pow(15)

    /** 固定小数（整数）の絶対値はこの値未満（10^18）。 */
    val FIXED_LIMIT: BigInteger = BigInteger.TEN.pow(18)

    /** 端数処理の番号は 0〜3。外は INVALID。 */
    fun mode(mode: Int) {
        if (mode < 0 || mode > 3) throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    /** 列挙の番号は 0〜n−1。外は INVALID。 */
    fun enumRange(v: Int, n: Int) {
        if (v < 0 || v >= n) throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    /** s を 3 桁ごとに , で区切る（s は 0 以上の ASCII の数字だけ・先頭の 0 なし）。 */
    fun commas(s: String): String {
        val sb = StringBuilder()
        val n = s.length
        for (i in 0 until n) {
            if (i > 0 && (n - i) % 3 == 0) sb.append(',')
            sb.append(s[i])
        }
        return sb.toString()
    }
}
