package com.mileagetechno.hikarikit.validate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datestext.DateText
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.isDig

/** 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（関数 id `validate.value.*`）。 */
object ValueCheck {
    /** 日付の形（YYYY-MM-DD など）を読む。sep が空なら YYYYMMDD。読めなければ null。{年, 月, 日}。 */
    internal fun dateParts(t: String, sep: String): IntArray? {
        val y: String
        val m: String
        val d: String
        if (sep.isNotEmpty()) {
            val s = sep[0]
            if (t.length != 10 || t[4] != s || t[7] != s) return null
            y = t.substring(0, 4)
            m = t.substring(5, 7)
            d = t.substring(8)
        } else {
            if (t.length != 8) return null
            y = t.substring(0, 4)
            m = t.substring(4, 6)
            d = t.substring(6)
        }
        if (!isDig(y) || !isDig(m) || !isDig(d)) return null
        val yy = y.toInt()
        val mm = m.toInt()
        val dd = d.toInt()
        if (yy < 1 || mm < 1 || mm > 12 || dd < 1 || dd > DateCore.dim(yy, mm)) return null
        return intArrayOf(yy, mm, dd)
    }

    private fun atext(c: Char): Boolean =
        (c in 'A'..'Z') || (c in 'a'..'z') || (c in '0'..'9') || "!#$%&'*+/=?^_`{|}~.-".indexOf(c) >= 0

    private fun alnum(c: Char): Boolean = (c in 'A'..'Z') || (c in 'a'..'z') || (c in '0'..'9')

    private fun inClass(bit: Int, o: Int): Boolean {
        return when (bit) {
            1 -> o in 0x30..0x39
            2 -> o in 0x41..0x5A
            4 -> o in 0x61..0x7A
            8 -> o in 0x21..0x7E && !((o in 0x30..0x39) || (o in 0x41..0x5A) || (o in 0x61..0x7A))
            16 -> o == 0x20
            32 -> (o in 0x30A1..0x30F6) || o == 0x30FB || o == 0x30FC
            64 -> (o in 0x3041..0x3096) || o == 0x30FC
            128 -> o in 0xFF61..0xFF9F
            256 -> o == 0x3000
            512 -> (o in 0xFF10..0xFF19) || (o in 0xFF21..0xFF3A) || (o in 0xFF41..0xFF5A)
            else -> (o in 0x4E00..0x9FFF) || (o in 0x3400..0x4DBF) || o == 0x3005 || o == 0x3006
        }
    }

    /** マスクの要素。kind は 'l' リテラル・それ以外は 9 A a Z N * K。 */
    internal class MaskItem(val kind: Char, val ch: Int)

    internal fun maskParse(mask: String): List<MaskItem> {
        val out = ArrayList<MaskItem>()
        var i = 0
        while (i < mask.length) {
            val c = mask.codePointAt(i)
            val n = Character.charCount(c)
            if (c == '\\'.code) {
                if (i + n >= mask.length) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK)
                val d = mask.codePointAt(i + n)
                out.add(MaskItem('l', d))
                i += n + Character.charCount(d)
            } else {
                val cls = c < 128 && "9AaZN*K".indexOf(c.toChar()) >= 0
                out.add(MaskItem(if (cls) c.toChar() else 'l', c))
                i += n
            }
        }
        return out
    }

    private fun maskOk(m: MaskItem, o: Int): Boolean {
        return when (m.kind) {
            'l' -> o == m.ch
            '9' -> o in 0x30..0x39
            'A' -> o in 0x41..0x5A
            'a' -> o in 0x61..0x7A
            'Z' -> (o in 0x41..0x5A) || (o in 0x61..0x7A)
            'N' -> (o in 0x30..0x39) || (o in 0x41..0x5A) || (o in 0x61..0x7A)
            '*' -> true
            else -> (o in 0x30A1..0x30F6) || o == 0x30FB || o == 0x30FC
        }
    }

    /** 日付の読み取り（和暦・漢数字なども）で読めるか。 */
    private fun dateOk(t: String): Boolean {
        try {
            DateText.parseDate(t)
        } catch (e: HikariKitDateException) {
            return false
        }
        return true
    }

    /** 整数の形か調べる。 */
    @JvmStatic
    fun isInteger(t: String): Boolean {
        val body = if (t.startsWith("+") || t.startsWith("-")) t.substring(1) else t
        return isDig(body) && body.length <= 38
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる。 */
    @JvmStatic
    fun isDecimal(t: String, prec: Int, scale: Int): Boolean {
        try {
            return isDecimalImpl(t, prec, scale)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_DECIMAL, arrayOf<Any?>(t, prec, scale))
        }
    }

    private fun isDecimalImpl(t: String, prec: Int, scale: Int): Boolean {
        if (prec < 1 || prec > 38 || scale < 0 || scale > prec) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_DECIMAL_SPEC)
        val body = if (t.startsWith("+") || t.startsWith("-")) t.substring(1) else t
        val dot = body.indexOf('.')
        val ip = if (dot < 0) body else body.substring(0, dot)
        val fp = if (dot < 0) "" else body.substring(dot + 1)
        if (!isDig(ip) || (dot >= 0 && !isDig(fp))) return false
        var z = 0
        while (z < ip.length && ip[z] == '0') z++
        return fp.length <= scale && ip.length - z <= prec - scale
    }

    /** 日付の形か調べる（mode 0 YYYY-MM-DD・1 区切り違いも・2 和暦などの読み取りで読めるか）。 */
    @JvmStatic
    fun isDate(t: String, mode: Int): Boolean {
        try {
            return isDateImpl(t, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_DATE, arrayOf<Any?>(t, mode))
        }
    }

    private fun isDateImpl(t: String, mode: Int): Boolean {
        if (mode < 0 || mode > 2) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        if (mode == 2) return dateOk(t)
        if (dateParts(t, "-") != null) return true
        return mode == 1 && (dateParts(t, "/") != null || dateParts(t, "") != null)
    }

    /** 時刻の形か調べる（mode 0 HH:MM・1 24:00 も・2 HH:MM:SS）。 */
    @JvmStatic
    fun isTime(t: String, mode: Int): Boolean {
        try {
            return isTimeImpl(t, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_TIME, arrayOf<Any?>(t, mode))
        }
    }

    private fun isTimeImpl(t: String, mode: Int): Boolean {
        if (mode < 0 || mode > 2) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        val n = if (mode == 2) 8 else 5
        if (t.length != n || t[2] != ':' || (mode == 2 && t[5] != ':')) return false
        val hh = t.substring(0, 2)
        val mm = t.substring(3, 5)
        val ss = if (mode == 2) t.substring(6) else "00"
        if (!isDig(hh) || !isDig(mm) || !isDig(ss)) return false
        val h = hh.toInt()
        val m = mm.toInt()
        val s = ss.toInt()
        if (mode == 1 && h == 24) return m == 0
        return h <= 23 && m <= 59 && s <= 59
    }

    /** 年月（YYYY-MM）の形か調べる。 */
    @JvmStatic
    fun isYearMonth(t: String): Boolean {
        if (t.length != 7 || t[4] != '-' || !isDig(t.substring(0, 4)) || !isDig(t.substring(5))) return false
        val m = t.substring(5).toInt()
        return t.substring(0, 4).toInt() >= 1 && m >= 1 && m <= 12
    }

    /** 郵便番号の形か調べる（存在は調べない）。 */
    @JvmStatic
    fun isPostal(t: String, mode: Int): Boolean {
        try {
            return isPostalImpl(t, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_POSTAL, arrayOf<Any?>(t, mode))
        }
    }

    private fun isPostalImpl(t: String, mode: Int): Boolean {
        if (mode < 0 || mode > 1) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        if (t.length == 8 && t[3] == '-') return isDig(t.substring(0, 3)) && isDig(t.substring(4))
        return mode == 1 && t.length == 7 && isDig(t)
    }

    /** メールアドレスの形か調べる。 */
    @JvmStatic
    fun isEmail(t: String, mode: Int): Boolean {
        try {
            return isEmailImpl(t, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_EMAIL, arrayOf<Any?>(t, mode))
        }
    }

    private fun isEmailImpl(t: String, mode: Int): Boolean {
        if (mode < 0 || mode > 1) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        if (MigrateCore.cpLen(t) > 254) return false
        val at = t.indexOf('@')
        if (at < 0 || t.indexOf('@', at + 1) >= 0) return false
        val local = t.substring(0, at)
        val domain = t.substring(at + 1)
        val ll = MigrateCore.cpLen(local)
        if (ll < 1 || ll > 64) return false
        for (c in local) {
            if (!atext(c)) return false
        }
        if (mode == 0 && (local[0] == '.' || local[local.length - 1] == '.' || local.indexOf("..") >= 0)) return false
        val labels = MigrateCore.splitStr(domain, ".")
        if (labels.size < 2) return false
        for (lb in labels) {
            val n = MigrateCore.cpLen(lb)
            if (n < 1 || n > 63 || lb[0] == '-' || lb[lb.length - 1] == '-') return false
            for (c in lb) {
                if (!alnum(c) && c != '-') return false
            }
        }
        return !isDig(labels[labels.size - 1])
    }

    /** 使える文字の種類だけでできているか調べる（classes は 1〜2047 のビットの和）。 */
    @JvmStatic
    fun isCharset(t: String, classes: Int): Boolean {
        try {
            return isCharsetImpl(t, classes)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_CHARSET, arrayOf<Any?>(t, classes))
        }
    }

    private fun isCharsetImpl(t: String, classes: Int): Boolean {
        if (classes < 1 || classes > 2047) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_CHARSET_CLASSES)
        var i = 0
        while (i < t.length) {
            val o = t.codePointAt(i)
            i += Character.charCount(o)
            var ok = false
            var bit = 1
            while (bit <= 1024 && !ok) {
                if ((classes and bit) != 0 && inClass(bit, o)) ok = true
                bit = bit shl 1
            }
            if (!ok) return false
        }
        return true
    }

    /** 型（マスク）に合うか調べる（999-9999 など）。 */
    @JvmStatic
    fun matchesMask(t: String, mask: String): Boolean {
        try {
            return matchesMaskImpl(t, mask)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_MATCHES_MASK, arrayOf<Any?>(t, mask))
        }
    }

    private fun matchesMaskImpl(t: String, mask: String): Boolean {
        val m = maskParse(mask)
        if (m.isEmpty()) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK)
        if (MigrateCore.cpLen(t) != m.size) return false
        var k = 0
        var i = 0
        while (i < t.length) {
            val o = t.codePointAt(i)
            i += Character.charCount(o)
            if (!maskOk(m[k], o)) return false
            k++
        }
        return true
    }

    /** 2 つの数を比べる（-1・0・1）。 */
    @JvmStatic
    fun compareDecimal(a: String, b: String): Int = try {
        compareDecimalImpl(a, b)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_COMPARE_DECIMAL, arrayOf<Any?>(a, b))
    }

    private fun compareDecimalImpl(a: String, b: String): Int =
        MigrateCore.decCmp(MigrateCore.readNumber(a, 0), MigrateCore.readNumber(b, 0))
}
