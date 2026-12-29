package com.mileagetechno.hikarikit.number

import com.mileagetechno.hikarikit.ComErrorDetail

/**
 * 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
 *
 * `isValid*` は形式の検査だけ（実在するかは分からない）。不正な入力は false。
 * `*CheckDigit` は不正な入力に [HikariKitNumberException]。
 */
object PublicCodes {

    private val PREFECTURES = arrayOf(
        "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
        "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
        "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
        "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
        "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県",
    )
    private const val SCHOOL_KINDS = "A1A2B1C1C2D1D2E1F1F2G1H1H2"

    // ---- 都道府県コード ---------------------------------------------------

    /** 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら null */
    @JvmStatic
    fun prefectureName(code: String?): String? {
        if (!isDigits(code, 2)) {
            return null
        }
        val n = code!!.toInt()
        return if (n in 1..47) PREFECTURES[n - 1] else null
    }

    // ---- 全国地方公共団体コード -------------------------------------------

    /**
     * 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。
     * @param body 第 1〜5 桁
     */
    @JvmStatic
    fun localGovernmentCodeCheckDigit(body: String): Int {
        try {
            return localGovernmentCodeCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun localGovernmentCodeCheckDigitImpl(body: String): Int {
        if (!isDigits(body, 5)) {
            throw HikariKitNumberException("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", NumberErrorCodes.BAD_PUBLIC_CODE_BODY)
        }
        val w = intArrayOf(6, 5, 4, 3, 2)
        var sum = 0
        for (i in 0 until 5) {
            sum += (body[i] - '0') * w[i]
        }
        return (11 - sum % 11) % 10
    }

    /** 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか */
    @JvmStatic
    fun isValidLocalGovernmentCode(code: String?): Boolean {
        if (code == null || !isDigits(code, 6) || prefectureName(code.substring(0, 2)) == null) {
            return false
        }
        return localGovernmentCodeCheckDigit(code.substring(0, 5)) == code[5] - '0'
    }

    // ---- 学校コード -------------------------------------------------------

    /**
     * 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
     * 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
     * @param body 先頭 12 桁（例 "B14821234567"）
     */
    @JvmStatic
    fun schoolCodeCheckDigit(body: String?): Int {
        try {
            return schoolCodeCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun schoolCodeCheckDigitImpl(body: String?): Int {
        if (body == null || body.length != 12 || body[0] < 'A' || body[0] > 'H' || !isDigits(body.substring(1), 11)) {
            throw HikariKitNumberException("学校コードの先頭 12 桁が不正です", NumberErrorCodes.BAD_PUBLIC_CODE_BODY)
        }
        return schoolCd(body, true)
    }

    /**
     * 学校コード（13 桁）として正しいか。
     * @param lenient true なら「積の桁を足さない計算」の検査数字も正しいとする。
     *   文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
     *   false（既定）なら文部科学省の資料どおりの計算だけを正しいとする。
     */
    @JvmStatic
    @JvmOverloads
    fun isValidSchoolCode(code: String?, lenient: Boolean = false): Boolean {
        if (code == null || code.length != 13 || !schoolBodyOk(code.substring(0, 12))) {
            return false
        }
        val c = code[12]
        if (c < '0' || c > '9') {
            return false
        }
        val cd = c - '0'
        return cd == schoolCd(code, true) || (lenient && cd == schoolCd(code, false))
    }

    /** 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁） */
    private fun schoolBodyOk(b: String): Boolean { // b は呼び出し側が先頭 12 文字に切ったもの
        val k = SCHOOL_KINDS.indexOf(b.substring(0, 2))
        if (k < 0 || k % 2 != 0) {
            return false
        }
        if (prefectureName(b.substring(2, 4)) == null) {
            return false
        }
        val div = b[4]
        if (div < '1' || div > '3') {
            return false
        }
        return isDigits(b.substring(5, 12), 7) && b[5] != '0'
    }

    private fun schoolCd(code: String, split: Boolean): Int {
        val letter = code[0] - 'A' + 1
        val digits = "0$letter" + code.substring(1, 12) // 先頭は A〜H なので letter は 1〜8
        var sum = 0
        for (i in digits.indices) {
            val p = (digits[i] - '0') * (if (i % 2 == 0) 1 else 2)
            sum += if (split) p / 10 + p % 10 else p
        }
        return (10 - sum % 10) % 10
    }

    // ---- 保険者番号 -------------------------------------------------------

    /**
     * 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
     * @param body 検証番号を除いた 7 桁（国民健康保険は 5 桁）
     */
    @JvmStatic
    fun insurerNumberCheckDigit(body: String): Int {
        try {
            return insurerNumberCheckDigitImpl(body)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, arrayOf<Any?>(body))
        }
    }

    private fun insurerNumberCheckDigitImpl(body: String): Int {
        if (!isDigits(body, 7) && !isDigits(body, 5)) {
            throw HikariKitNumberException("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", NumberErrorCodes.BAD_PUBLIC_CODE_BODY)
        }
        var sum = 0
        for (n in 1..body.length) {
            val p = (body[body.length - n] - '0') * (if (n % 2 == 1) 2 else 1)
            sum += p / 10 + p % 10
        }
        return (10 - sum % 10) % 10
    }

    /** 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか */
    @JvmStatic
    fun isValidInsurerNumber(code: String?): Boolean {
        if (code == null || (!isDigits(code, 8) && !isDigits(code, 6))) {
            return false
        }
        return insurerNumberCheckDigit(code.substring(0, code.length - 1)) == code[code.length - 1] - '0'
    }

    private fun isDigits(s: String?, len: Int): Boolean {
        if (s == null || s.length != len) {
            return false
        }
        for (c in s) {
            if (c < '0' || c > '9') {
                return false
            }
        }
        return true
    }
}
