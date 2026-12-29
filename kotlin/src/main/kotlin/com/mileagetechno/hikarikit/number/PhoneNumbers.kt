package com.mileagetechno.hikarikit.number

import com.mileagetechno.hikarikit.ComErrorDetail

/**
 * 電話番号・郵便番号の整形。
 *
 * 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
 * 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
 * （まだ使われていない番号の範囲など）はエラーにする。
 */
object PhoneNumbers {
    // 文字列の == を並べると Kotlin が文字列の switch にして、ハッシュが同じで中身が違う（あり得ない）分岐を作るので、集合で調べる
    private val MOBILE_PREFIXES: Set<String> = hashSetOf("070", "080", "090", "060", "050", "020")
    private val FREE_PREFIXES: Set<String> = hashSetOf("0120", "0570", "0990", "0180")

    private val RULES: Map<String, Int> = HashMap<String, Int>().also { map ->
        for (r in PhoneAreaTable.RULES.split(";")) {
            val eq = r.indexOf('=')
            map[r.substring(0, eq)] = r.substring(eq + 1).toInt()
        }
    }

    /**
     * 電話番号をハイフン区切りにする。
     * - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
     *   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
     * - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
     * - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
     * - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
     *
     * 上のどれにも当たらないものは [HikariKitNumberException]。
     */
    @JvmStatic
    fun formatPhone(s: String?): String {
        try {
            return formatPhoneImpl(s)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_PHONE, arrayOf<Any?>(s))
        }
    }

    private fun formatPhoneImpl(s: String?): String {
        val d = phoneDigits(s)
        if (d == null || !d.startsWith("0")) {
            throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_PHONE)
        }
        val n = d.length
        if (n == 11 && d.startsWith("0800")) {
            return d.substring(0, 4) + "-" + d.substring(4, 7) + "-" + d.substring(7)
        }
        if (n == 11) {
            val p3 = d.substring(0, 3)
            if (MOBILE_PREFIXES.contains(p3)) {
                return p3 + "-" + d.substring(3, 7) + "-" + d.substring(7)
            }
        }
        if (n == 10) {
            val p4 = d.substring(0, 4)
            if (FREE_PREFIXES.contains(p4)) {
                return p4 + "-" + d.substring(4, 7) + "-" + d.substring(7)
            }
            if (d[1] != '0') {
                for (k in 6 downTo 2) {
                    val len = RULES[d.substring(0, k)]
                    if (len != null) {
                        return d.substring(0, len) + "-" + d.substring(len, 6) + "-" + d.substring(6)
                    }
                }
            }
        }
        throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_PHONE)
    }

    /** 電話番号として整形できれば true */
    @JvmStatic
    fun isValidPhone(s: String?): Boolean =
        try {
            formatPhone(s)
            true
        } catch (e: HikariKitNumberException) {
            false
        }

    /** 数字だけにする（+81 は 0 に）。使えない文字があれば null */
    private fun phoneDigits(s: String?): String? {
        if (s == null) {
            return null
        }
        val sb = StringBuilder()
        for (ch in s) {
            var c = ch
            if (c in '０'..'９') {
                c = (c.code - 0xFEE0).toChar()
            } else if (c == '＋') {
                c = '+'
            }
            if (c in '0'..'9' || c == '+') {
                sb.append(c)
            } else if (" 　-‐−ー－―()（）.".indexOf(c) < 0) {
                return null
            }
        }
        var d = sb.toString()
        if (d.startsWith("+81")) {
            d = "0" + d.substring(3)
        }
        return if (d.indexOf('+') >= 0) null else d
    }

    /**
     * 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
     * 7 桁でなければ [HikariKitNumberException]（実在するかは確かめない）。
     */
    @JvmStatic
    fun formatPostalCode(s: String?): String {
        try {
            return formatPostalCodeImpl(s)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, arrayOf<Any?>(s))
        }
    }

    private fun formatPostalCodeImpl(s: String?): String {
        if (s == null) {
            throw invalid(null, NumberErrorCodes.CANNOT_FORMAT_POSTAL)
        }
        var a = 0
        var b = s.length
        while (a < b && (s[a] == ' ' || s[a] == '　')) {
            a++
        }
        while (b > a && (s[b - 1] == ' ' || s[b - 1] == '　')) {
            b--
        }
        var t = s.substring(a, b)
        if (t.startsWith("〒")) {
            t = t.substring(1)
        }
        t = CheckDigits.normalize(t)!!
        if (t.length != 7) {
            throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_POSTAL)
        }
        for (c in t) {
            if (c < '0' || c > '9') {
                throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_POSTAL)
            }
        }
        return t.substring(0, 3) + "-" + t.substring(3)
    }

    private fun invalid(s: String?, code: String) = HikariKitNumberException("整形できない番号です", code)
}
