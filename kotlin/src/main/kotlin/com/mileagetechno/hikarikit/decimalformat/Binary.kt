package com.mileagetechno.hikarikit.decimalformat

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）。 */
object Binary {
    private fun binSize(digits: Int, table: Int): Int =
        if (table == 0) {
            if (digits <= 4) 2 else if (digits <= 9) 4 else 8
        } else {
            if (digits <= 2) 1 else if (digits <= 4) 2 else if (digits <= 9) 4 else 8
        }

    /** 桁数（1〜18）→ バイト数。table 0 は 2-4-8・1 は 1-2-4-8。 */
    @JvmStatic
    fun size(digits: Int, table: Int): Int {
        try {
            return sizeImpl(digits, table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_SIZE, arrayOf<Any?>(digits, table))
        }
    }

    private fun sizeImpl(digits: Int, table: Int): Int {
        Core.checkEnum(table, 2)
        Core.checkDigits(digits)
        return binSize(digits, table)
    }

    /**
     * 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ RANGE・1 桁数で上位を切り捨てる・
     * 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。
     */
    @JvmStatic
    fun encode(value: Long, digits: Int, signed: Boolean, endian: Int, table: Int, overflow: Int): ByteArray {
        try {
            return encodeImpl(value, digits, signed, endian, table, overflow)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_ENCODE, arrayOf<Any?>(value, digits, signed, endian, table, overflow))
        }
    }

    private fun encodeImpl(value: Long, digits: Int, signed: Boolean, endian: Int, table: Int, overflow: Int): ByteArray {
        Core.checkEnum(endian, 2)
        Core.checkEnum(table, 2)
        Core.checkEnum(overflow, 3)
        Num.checkLongArg(value)
        Core.checkDigits(digits)
        val size = binSize(digits, table)
        val mod = BigInteger.ONE.shiftLeft(size * 8)
        val v: BigInteger = if (overflow == 2) {
            BigInteger.valueOf(value).mod(mod)
        } else {
            val (mag, neg) = Core.storeMagnitude(value, digits, signed, overflow)
            val a = BigInteger.valueOf(mag)
            (if (neg) a.negate() else a).mod(mod)
        }
        val out = ByteArray(size)
        for (i in 0 until size) {
            val b = v.shiftRight(8 * i).toInt() and 0xFF
            out[if (endian == 0) size - 1 - i else i] = b.toByte()
        }
        return out
    }

    /** バイナリを読む。長さが合わなければ PARSE。check なら PICTURE の桁数に収まらない値は RANGE。 */
    @JvmStatic
    fun decode(data: ByteArray, digits: Int, signed: Boolean, endian: Int, table: Int, check: Boolean): Long {
        try {
            return decodeImpl(data, digits, signed, endian, table, check)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_DECODE, arrayOf<Any?>(data, digits, signed, endian, table, check))
        }
    }

    private fun decodeImpl(data: ByteArray, digits: Int, signed: Boolean, endian: Int, table: Int, check: Boolean): Long {
        Core.checkEnum(endian, 2)
        Core.checkEnum(table, 2)
        Core.checkDigits(digits)
        val size = binSize(digits, table)
        if (data.size != size) throw HikariKitError.parse("バイト数が合いません", null, DecimalFormatErrorCodes.BYTE_LENGTH_MISMATCH)
        var v = BigInteger.ZERO
        for (i in 0 until size) {
            val b = data[if (endian == 0) i else size - 1 - i].toInt() and 0xFF
            v = v.shiftLeft(8).or(BigInteger.valueOf(b.toLong()))
        }
        if (signed && v >= BigInteger.ONE.shiftLeft(size * 8 - 1)) v = v.subtract(BigInteger.ONE.shiftLeft(size * 8))
        if (v.abs() > Num.I64) throw HikariKitError.range("64 ビットに入りません", BizcoreErrorCodes.INT64_OVERFLOW)
        if (check && v.abs() >= BigInteger.TEN.pow(digits)) throw HikariKitError.range("PICTURE の桁数に収まりません", DecimalFormatErrorCodes.PICTURE_OVERFLOW)
        return v.toLong()
    }
}
