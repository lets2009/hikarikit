package com.mileagetechno.hikarikit.bizcore

import com.mileagetechno.hikarikit.ComErrorCodes
import java.math.BigInteger

/**
 * 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
 *
 * 端数処理の番号: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
 * 負の数は 0 を中心に対称（絶対値で処理して符号を戻す）。
 *
 * 途中の値が 64 ビットを超える計算は [BigInteger] で行う（答えが 64 ビットに入るなら答えを返す）。
 */
object Num {
    @JvmField
    val I64: BigInteger = BigInteger.valueOf(Long.MAX_VALUE)

    @JvmField
    val NEG_I64: BigInteger = I64.negate()
    const val ROUND_DOWN = 0
    const val HALF_UP = 1
    const val ROUND_UP = 2
    const val HALF_EVEN = 3
    const val HALF_DOWN = 4

    const val INT64_MAX = Long.MAX_VALUE
    const val INT64_MIN = Long.MIN_VALUE
    const val INT32_MAX = Int.MAX_VALUE
    const val INT32_MIN = Int.MIN_VALUE

    @JvmField
    val BIG_I64_MAX: BigInteger = I64

    @JvmField
    val BIG_I64_MIN_NEG: BigInteger = NEG_I64

    private val TWO: BigInteger = BigInteger.valueOf(2)

    @JvmStatic
    fun big(v: Long): BigInteger = BigInteger.valueOf(v)

    /** 10^k。 */
    @JvmStatic
    fun pow10(k: Int): BigInteger = BigInteger.TEN.pow(k)

    /** 空でなく、ASCII の 0〜9 だけか。 */
    @JvmStatic
    fun isAsciiDigits(s: String?): Boolean {
        if (s == null || s.isEmpty()) return false
        for (c in s) if (c < '0' || c > '9') return false
        return true
    }

    /** |x| が 2^63−1 を超えたら RANGE。x を返す（BigInteger のまま）。 */
    @JvmStatic
    fun checkBig(x: BigInteger): BigInteger {
        if (x > I64 || x < NEG_I64) throw HikariKitError.range("64 ビットの整数に入りません", BizcoreErrorCodes.INT64_OVERFLOW)
        return x
    }

    /** |x| が 2^63−1 を超えたら RANGE。long にして返す。 */
    @JvmStatic
    fun checkI64(x: BigInteger): Long = checkBig(x).toLong()

    /** 床の割り算（Python の //）。d は正でも負でもよい。 */
    @JvmStatic
    fun floorDiv(a: BigInteger, d: BigInteger): BigInteger {
        val qr = a.divideAndRemainder(d)
        if (qr[1].signum() != 0 && qr[1].signum() != d.signum()) return qr[0].subtract(BigInteger.ONE)
        return qr[0]
    }

    /** long の引数の −2^63 はどの関数でも受けない（INVALID）。 */
    @JvmStatic
    fun checkLongArg(x: Long): Long {
        if (x == Long.MIN_VALUE) throw HikariKitError.invalidMsg("64 ビットの最小値は受けません", ComErrorCodes.INT64_MIN)
        return x
    }

    /** 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ INVALID。 */
    @JvmStatic
    fun checkRoundMode(mode: Int, allowHalfDown: Boolean = false): Int {
        if (mode < 0 || mode > (if (allowHalfDown) 4 else 3)) throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM)
        return mode
    }

    /** n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す。 */
    @JvmStatic
    fun roundDiv(n: BigInteger, d: BigInteger, mode: Int): BigInteger {
        if (d.signum() <= 0) throw HikariKitError.invalidMsg("割る数が 0 以下です", BizcoreErrorCodes.BAD_DIVISOR)
        if (mode < 0 || mode > 4) throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM)
        val neg = n.signum() < 0
        val a = if (neg) n.negate() else n
        val qr = a.divideAndRemainder(d)
        val q = qr[0]
        val r = qr[1]
        val up: Boolean = if (r.signum() == 0 || mode == ROUND_DOWN) {
            false
        } else if (mode == ROUND_UP) {
            true
        } else {
            val c = r.multiply(TWO).compareTo(d)
            if (c != 0) c > 0 else if (mode == HALF_UP) true else if (mode == HALF_EVEN) q.testBit(0) else false
        }
        val v = if (up) q.add(BigInteger.ONE) else q
        return if (neg) v.negate() else v
    }

    /** n ÷ d（d > 0）を端数処理した整数（long 版）。 */
    @JvmStatic
    fun roundDiv(n: Long, d: Long, mode: Int): Long {
        if (n == Long.MIN_VALUE || d <= 0) return roundDiv(big(n), big(d), mode).toLong()
        if (mode < 0 || mode > 4) throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM)
        val neg = n < 0
        val a = if (neg) -n else n
        val q = a / d
        val r = a % d
        val up: Boolean = if (r == 0L || mode == ROUND_DOWN) {
            false
        } else if (mode == ROUND_UP) {
            true
        } else {
            // 2r と d の比べ（2r があふれないように r と d − r を比べる）
            val rest = d - r
            if (r != rest) r > rest else if (mode == HALF_UP) true else if (mode == HALF_EVEN) (q and 1L) == 1L else false
        }
        val v = if (up) q + 1 else q
        return if (neg) -v else v
    }

    /** a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit を超えたら RANGE。 */
    @JvmStatic
    fun muldiv(a: Long, b: Long, c: Long, mode: Int, limit: Long = Long.MAX_VALUE): Long {
        val v = roundDiv(big(a).multiply(big(b)), big(c), mode)
        val lim = big(limit)
        if (v > lim || v < lim.negate()) throw HikariKitError.range("答えが範囲に入りません", BizcoreErrorCodes.ANSWER_OUT_OF_RANGE)
        return v.toLong()
    }

    /** n（0 以上）の平方根の整数部（ニュートン法）。 */
    @JvmStatic
    fun isqrt(n: BigInteger): BigInteger {
        if (n.signum() < 0) throw HikariKitError.invalidMsg("負の数の平方根です", BizcoreErrorCodes.NEGATIVE_SQRT)
        if (n.signum() == 0) return BigInteger.ZERO
        var x = BigInteger.ONE.shiftLeft((n.bitLength() + 1) / 2)
        while (true) {
            val y = x.add(n.divide(x)).shiftRight(1)
            if (y >= x) return x
            x = y
        }
    }

    /** 整数の形 `-?[0-9]+`（ASCII だけ）か。 */
    @JvmStatic
    fun isIntShape(s: String?): Boolean {
        if (s == null) return false
        val st = if (s.startsWith("-")) 1 else 0
        if (s.length == st) return false
        for (i in st until s.length) if (s[i] < '0' || s[i] > '9') return false
        return true
    }

    /**
     * 文字列の中の整数（spec・表の欄など）。形は `-?[0-9]+`（ASCII だけ。`+`・空白・全角は不可）で 18 桁まで。
     * 形の誤り・18 桁を超える・lo 未満は INVALID@where。hi を超えると INVALID@where（rangeIsError なら RANGE）。
     */
    @JvmStatic
    fun parseAsciiInt(s: String?, lo: Long?, hi: Long?, where: String?, rangeIsError: Boolean = false): Long {
        if (s == null || !isIntShape(s) || (if (s.startsWith("-")) s.length - 1 else s.length) > 18) {
            throw HikariKitError.invalid(where, "整数ではありません", BizcoreErrorCodes.NOT_INTEGER)
        }
        val v = s.toLong()
        if (lo != null && v < lo) throw HikariKitError.invalid(where, "範囲の外です", BizcoreErrorCodes.INTEGER_NOT_ALLOWED)
        if (hi != null && v > hi) {
            if (rangeIsError) throw HikariKitError.range("範囲の外です", BizcoreErrorCodes.INTEGER_TOO_LARGE)
            throw HikariKitError.invalid(where, "範囲の外です", BizcoreErrorCodes.INTEGER_NOT_ALLOWED)
        }
        return v
    }

    @JvmStatic
    fun parseAsciiInt(s: String?, where: String?): Long = parseAsciiInt(s, null, null, where, false)
}
