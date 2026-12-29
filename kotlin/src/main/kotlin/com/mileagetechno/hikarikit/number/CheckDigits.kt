package com.mileagetechno.hikarikit.number

import com.mileagetechno.hikarikit.ComErrorDetail

/**
 * 番号の検査用数字（チェックデジット）。
 *
 * `isValid*` は形式の検査だけを行う（実在する番号かどうかは分からない）。
 * 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
 * 必要なら先に [normalize] を通す。
 *
 * `*CheckDigit` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
 * 不正な入力は [HikariKitNumberException]。
 */
object CheckDigits {

    // ---- 個人番号（マイナンバー） ------------------------------------------

    /**
     * 個人番号の検査用数字（番号法施行令 第 8 条）。
     * @param body 先頭 11 桁
     */
    @JvmStatic
    fun myNumberCheckDigit(body: String): Int {
        try {
            return myNumberCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun myNumberCheckDigitImpl(body: String): Int {
        requireDigits(body, 11, "個人番号の先頭 11 桁")
        var sum = 0
        for (n in 1..11) {
            val p = body[11 - n] - '0'
            val q = if (n <= 6) n + 1 else n - 5
            sum += p * q
        }
        val r = sum % 11
        return if (r <= 1) 0 else 11 - r
    }

    /** 個人番号（12 桁）として正しいか */
    @JvmStatic
    fun isValidMyNumber(s: String?): Boolean =
        s != null && isDigits(s, 12) && myNumberCheckDigit(s.substring(0, 11)) == s[11] - '0'

    // ---- 法人番号 -----------------------------------------------------------

    /**
     * 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
     * @param body 基礎番号 12 桁
     */
    @JvmStatic
    fun corporateNumberCheckDigit(body: String): Int {
        try {
            return corporateNumberCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun corporateNumberCheckDigitImpl(body: String): Int {
        requireDigits(body, 12, "法人番号の基礎番号 12 桁")
        var sum = 0
        for (n in 1..12) {
            val p = body[12 - n] - '0'
            sum += p * (if (n % 2 == 1) 1 else 2)
        }
        return 9 - sum % 9
    }

    /** 法人番号（13 桁）として正しいか */
    @JvmStatic
    fun isValidCorporateNumber(s: String?): Boolean =
        s != null && isDigits(s, 13) && corporateNumberCheckDigit(s.substring(1)) == s[0] - '0'

    /** 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ */
    @JvmStatic
    fun isValidInvoiceNumber(s: String?): Boolean =
        s != null && s.length == 14 && s[0] == 'T' && isValidCorporateNumber(s.substring(1))

    // ---- GTIN（JAN など） ----------------------------------------------------

    /**
     * GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
     * @param body 検査用数字を除いた 7・11・12・13 桁
     */
    @JvmStatic
    fun gtinCheckDigit(body: String): Int {
        try {
            return gtinCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun gtinCheckDigitImpl(body: String): Int {
        requireDigits(body, -1, "GTIN")
        val len = body.length
        if (len != 7 && len != 11 && len != 12 && len != 13) {
            throw HikariKitNumberException("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", NumberErrorCodes.BAD_GTIN_LENGTH)
        }
        var sum = 0
        for (n in 1..len) {
            val p = body[len - n] - '0'
            sum += p * (if (n % 2 == 1) 3 else 1)
        }
        return (10 - sum % 10) % 10
    }

    /** GTIN（8・12・13・14 桁）として正しいか */
    @JvmStatic
    fun isValidGtin(s: String?): Boolean {
        if (s == null || !isDigits(s, -1)) {
            return false
        }
        val len = s.length
        if (len != 8 && len != 12 && len != 13 && len != 14) {
            return false
        }
        return gtinCheckDigit(s.substring(0, len - 1)) == s[len - 1] - '0'
    }

    // ---- Luhn ---------------------------------------------------------------

    /** Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上 */
    @JvmStatic
    fun luhnCheckDigit(body: String): Int {
        try {
            return luhnCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun luhnCheckDigitImpl(body: String): Int {
        requireDigits(body, -1, "Luhn")
        val len = body.length
        var sum = 0
        for (n in 1..len) {
            var x = body[len - n] - '0'
            if (n % 2 == 1) {
                x *= 2
                if (x > 9) {
                    x -= 9
                }
            }
            sum += x
        }
        return (10 - sum % 10) % 10
    }

    /** Luhn で正しいか（2 桁以上） */
    @JvmStatic
    fun isValidLuhn(s: String?): Boolean {
        if (s == null || !isDigits(s, -1) || s.length < 2) {
            return false
        }
        return luhnCheckDigit(s.substring(0, s.length - 1)) == s[s.length - 1] - '0'
    }

    // ---- 正規化 ---------------------------------------------------------------

    /** 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null */
    @JvmStatic
    fun normalize(s: String?): String? {
        if (s == null) {
            return null
        }
        val sb = StringBuilder(s.length)
        for (ch in s) {
            var c = ch
            when (c) {
                ' ', '　', '-', '‐', '−', 'ー', '－', '―' -> continue
                else -> {}
            }
            if (c in '０'..'９' || c in 'Ａ'..'Ｚ' || c in 'ａ'..'ｚ') {
                c = (c.code - 0xFEE0).toChar()
            }
            sb.append(c)
        }
        return sb.toString()
    }

    // ---- 内部 -----------------------------------------------------------------

    /** 半角数字だけで、len 桁（len<0 なら 1 桁以上） */
    internal fun isDigits(s: String, len: Int): Boolean {
        if (s.isEmpty() || (len >= 0 && s.length != len)) {
            return false
        }
        for (c in s) {
            if (c < '0' || c > '9') {
                return false
            }
        }
        return true
    }

    private fun requireDigits(s: String, len: Int, what: String) {
        if (!isDigits(s, len)) {
            throw HikariKitNumberException(what + "は半角数字" + (if (len >= 0) "$len 桁" else "") + "で指定してください", NumberErrorCodes.BAD_DIGITS)
        }
    }
}
