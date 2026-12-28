package com.mileagetechno.hikarikit.decimalformat

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** decimal_format の内部の部品（引数の確かめ・値の書き込み）。公開しない。 */
internal object Core {
    /** 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る。 */
    const val MAX_DIGITS = 18

    /** パック 10 進の読み取りで受けるバイト数（31 桁＋符号）。 */
    const val MAX_PACKED_BYTES = 16

    /** ゾーン 10 進の読み取りで受けるバイト数。 */
    const val MAX_ZONED_BYTES = 31

    fun checkDigits(digits: Int) {
        if (digits < 1 || digits > MAX_DIGITS) throw HikariKitError.invalidMsg("桁数が 1〜18 の外です", DecimalFormatErrorCodes.BAD_DIGIT_COUNT)
    }

    fun checkEnum(v: Int, n: Int) {
        if (v < 0 || v >= n) throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    fun pow10(k: Int): Long {
        var r = 1L
        for (i in 0 until k) r *= 10
        return r
    }

    /** 書き込む値の絶対値と負かどうか。overflow 0 は入らなければ RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。 */
    fun storeMagnitude(value: Long, digits: Int, signed: Boolean, overflow: Int): Pair<Long, Boolean> {
        // overflow は呼び出し側（Packed・Zoned・Binary の encode）が 0 か 1 だけに確かめ済み
        val lim = pow10(digits)
        var neg = value < 0
        var a = Math.abs(value)
        if (overflow == 0) {
            if (a >= lim || (neg && !signed)) throw HikariKitError.range("桁があふれます", DecimalFormatErrorCodes.DIGITS_OVERFLOW)
            return a to neg
        }
        a %= lim
        if (!signed) neg = false
        if (a == 0L) neg = false
        return a to neg
    }

    /** 上位 4 ビット・下位 4 ビットの 16 進の並び（半バイトの配列）。 */
    fun nibbles(data: ByteArray): IntArray {
        val n = IntArray(data.size * 2)
        for (i in data.indices) {
            n[2 * i] = (data[i].toInt() shr 4) and 15
            n[2 * i + 1] = data[i].toInt() and 15
        }
        return n
    }
}
