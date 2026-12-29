package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import java.time.LocalDate

/**
 * 和暦（元号）の変換。
 *
 * 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
 * 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
 */
object Wareki {

    /** 書式 */
    enum class Style {
        /** 令和元年5月1日 */
        KANJI,

        /** 令和1年5月1日 */
        KANJI_NUM,

        /** R1.5.1 */
        ALPHA,

        /** R01.05.01 */
        ALPHA_PAD,
    }

    /** 扱う最初の日 */
    @JvmField
    val MIN_DATE: LocalDate = LocalDate.of(1873, 1, 1)

    private val ERAS = Era.values()
    private val SHORT_KANJI = arrayOf("明", "大", "昭", "平", "令")

    /** 日付の元号。範囲外は [HikariKitDateException]（RANGE） */
    @JvmStatic
    fun eraOf(date: LocalDate): Era {
        if (date.isBefore(MIN_DATE)) {
            throw HikariKitDateException(HikariKitDateException.Kind.RANGE, "1873-01-01 より前は扱えません", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        }
        // MIN_DATE（最初の元号の初日）以後と確かめたので、新しい元号から順に見て、どれにも当たらなければ最初の元号
        for (i in ERAS.size - 1 downTo 1) {
            if (!date.isBefore(ERAS[i].start)) {
                return ERAS[i]
            }
        }
        return ERAS[0]
    }

    /** 和暦の年（元年は 1） */
    @JvmStatic
    fun eraYear(date: LocalDate): Int = date.year - eraOf(date).start.year + 1

    /**
     * 元号・和暦年・月・日 → 日付。
     * その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
     */
    @JvmStatic
    fun toDate(era: Era, eraYear: Int, month: Int, day: Int): LocalDate {
        if (eraYear < 1 || eraYear > 9999 - era.start.year + 1) {
            throw invalid(DateErrorCodes.BAD_ERA_YEAR, "和暦の年が不正です")
        }
        val y = era.start.year + eraYear - 1
        if (month < 1 || month > 12 || day < 1 || day > DateUtil.daysInMonth(y, month)) {
            throw invalid(ComErrorCodes.NO_SUCH_DATE, "存在しない日付です")
        }
        val d = LocalDate.of(y, month, day)
        if (d.isBefore(MIN_DATE)) {
            throw HikariKitDateException(HikariKitDateException.Kind.RANGE, "1873-01-01 より前は扱えません", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        }
        if (eraOf(d) != era) {
            throw invalid(DateErrorCodes.OUTSIDE_ERA, "${era.kanji}の期間外です")
        }
        return d
    }

    /** 和暦の文字列にする（既定は [Style.KANJI]） */
    @JvmStatic
    @JvmOverloads
    fun format(date: LocalDate, style: Style = Style.KANJI): String {
        try {
            return formatImpl(date, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_WAREKI_FORMAT, arrayOf<Any?>(date, style.ordinal))
        }
    }

    private fun formatImpl(date: LocalDate, style: Style): String {
        val era = eraOf(date)
        val ey = eraYear(date)
        val m = date.monthValue
        val d = date.dayOfMonth
        // 書き方は 4 つだけ。最後を else にして、あり得ない「どれでもない」の分岐を作らない
        if (style == Style.KANJI) return era.kanji + (if (ey == 1) "元" else ey.toString()) + "年${m}月${d}日"
        if (style == Style.KANJI_NUM) return "${era.kanji}${ey}年${m}月${d}日"
        if (style == Style.ALPHA) return "${era.letter}$ey.$m.$d"
        return "${era.letter}${pad2(ey)}.${pad2(m)}.${pad2(d)}"
    }

    private fun pad2(n: Int): String = if (n < 10) "0$n" else n.toString()

    /**
     * 和暦の文字列を読む。
     * ```
     * 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
     * R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
     * ```
     * 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
     */
    @JvmStatic
    fun parse(text: String?): LocalDate {
        try {
            return parseImpl(text)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_WAREKI_PARSE, arrayOf<Any?>(text))
        }
    }

    private fun parseImpl(text: String?): LocalDate {
        if (text == null) {
            throw parseError(null)
        }
        var s = normalize(text)
        if (s.length == 7 && s[0] in '1'..'5' && s.all { it in '0'..'9' }) {
            // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
            s = ERAS[s[0] - '1'].letter.toString() + s.substring(1, 3) + "." + s.substring(3, 5) + "." + s.substring(5, 7)
        }
        val pos = intArrayOf(0)

        var era: Era? = null
        for (e in ERAS) {
            if (s.startsWith(e.kanji)) {
                era = e
                pos[0] = e.kanji.length
                break
            }
        }
        var i = 0
        while (era == null && i < ERAS.size) {
            if (s.startsWith(SHORT_KANJI[i])) {
                era = ERAS[i]
                pos[0] = 1
            }
            i++
        }
        if (era == null && s.isNotEmpty()) {
            val c = Character.toUpperCase(s[0])
            for (e in ERAS) {
                if (c == e.letter && s[0].code < 0x80) {
                    era = e
                    pos[0] = 1
                    break
                }
            }
        }
        if (era == null) {
            throw parseError(text)
        }

        val ey: Int
        if (s.startsWith("元", pos[0])) {
            ey = 1
            pos[0]++
        } else {
            ey = readNumber(s, pos, text)
        }
        val sep1 = readSeparator(s, pos, '年')
        if (sep1 == 0) {
            throw parseError(text)
        }
        val m = readNumber(s, pos, text)
        val sep2 = readSeparator(s, pos, '月')
        if (sep2 == 0 || sep1 != sep2) {
            throw parseError(text)
        }
        val d = readNumber(s, pos, text)
        if (sep1 == 1 && s.startsWith("日", pos[0])) {
            pos[0]++
        }
        if (pos[0] != s.length) {
            throw parseError(text)
        }
        return toDate(era, ey, m, d)
    }

    /** 全角英数記号→半角、空白を除く */
    private fun normalize(text: String): String {
        val sb = StringBuilder(text.length)
        for (ch in text) {
            var c = ch
            if (c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　') {
                continue
            }
            if (c in '！'..'～') {
                c = (c.code - 0xFF01 + 0x21).toChar()
            }
            sb.append(c)
        }
        return sb.toString()
    }

    private fun readNumber(s: String, pos: IntArray, original: String): Int {
        var p = pos[0]
        var v = 0
        var n = 0
        while (p < s.length && s[p] in '0'..'9') {
            if (n >= 4) {
                throw parseError(original)
            }
            v = v * 10 + (s[p] - '0')
            p++
            n++
        }
        if (n == 0) {
            throw parseError(original)
        }
        pos[0] = p
        return v
    }

    /** 1=漢字, 2=記号, 0=なし */
    private fun readSeparator(s: String, pos: IntArray, kanji: Char): Int {
        if (pos[0] >= s.length) {
            return 0
        }
        val c = s[pos[0]]
        if (c == kanji) {
            pos[0]++
            return 1
        }
        if (c == '.' || c == '/' || c == '-') {
            pos[0]++
            return 2
        }
        return 0
    }

    private fun parseError(text: String?) =
        HikariKitDateException(HikariKitDateException.Kind.PARSE, "和暦として読めません", DateErrorCodes.WAREKI_UNREADABLE)

    private fun invalid(code: String, message: String) = HikariKitDateException(HikariKitDateException.Kind.INVALID, message, code)
}
