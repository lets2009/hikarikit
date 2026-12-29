package com.mileagetechno.hikarikit.time

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num

/** 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。関数 id `time.duration.*`。 */
object Duration {
    /** 時間の上限（99999 時間 59 分）。勤怠などが使う内部の値。 */
    const val DUR_MAX = 5999999L

    /** 秒の上限 */
    private const val SEC_MAX = (DUR_MAX + 1) * 60 - 1

    private fun pow10(k: Int): Long {
        var v = 1L
        for (i in 0 until k) v *= 10
        return v
    }

    /** 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に RANGE）。 */
    private fun durationMinutes(text: String): Long {
        val s = TimeText.readText(text)
        val colon = s.indexOf(':')
        if (colon >= 0) {
            val h = s.substring(0, colon)
            val mm = s.substring(colon + 1)
            if (!(h.length in 1..5 && TimeText.digits(h) && mm.length == 2 && TimeText.digits(mm))) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
            if (mm.toInt() > 59) throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59)
            return h.toLong() * 60 + mm.toInt()
        }
        val jk = s.indexOf("時間")
        if (jk >= 0) {
            val hp = s.substring(0, jk)
            val rest = s.substring(jk + 2)
            val dot = hp.indexOf('.')
            if (dot >= 0) {
                val ip = hp.substring(0, dot)
                val fp = hp.substring(dot + 1)
                if (rest.isNotEmpty() || !TimeText.digits(ip) || ip.length > 5 || !TimeText.digits(fp)) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
                if (fp.length > 4) throw HikariKitError.invalidMsg("小数点以下は 4 桁までです", BizcoreErrorCodes.TOO_MANY_DECIMALS)
                val d = pow10(fp.length)
                val num = (ip.toLong() * d + fp.toLong()) * 60
                if (num % d != 0L) throw HikariKitError.invalidMsg("分で割り切れません（丸めるなら from_decimal）", TimeErrorCodes.NOT_WHOLE_MINUTE)
                return num / d
            }
            if (!(TimeText.digits(hp) && hp.length <= 5)) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
            val h = hp.toLong()
            if (rest.isEmpty()) return h * 60
            if (rest == "半") return h * 60 + 30
            if (rest.endsWith("分") && rest.length - 1 in 1..2 && TimeText.digits(rest.substring(0, rest.length - 1))) {
                val m = rest.substring(0, rest.length - 1).toInt()
                if (m > 59) throw HikariKitError.invalidMsg("分は 0〜59 です", TimeErrorCodes.MINUTE_OVER_59)
                return h * 60 + m
            }
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
        }
        if (s.endsWith("分") && s.length - 1 in 1..7 && TimeText.digits(s.substring(0, s.length - 1))) {
            val v = s.substring(0, s.length - 1).toLong()
            if (v > DUR_MAX) throw HikariKitError.range("時間が大きすぎます", TimeErrorCodes.DURATION_OUT_OF_RANGE)
            return v
        }
        throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
    }

    /**
     * 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
     * 読めない形は PARSE、小数が分で割り切れないものは INVALID、99999 時間 59 分の外は RANGE。
     */
    @JvmStatic
    fun parse(text: String): Int {
        try {
            return parseImpl(text)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_PARSE, arrayOf<Any?>(text))
        }
    }

    private fun parseImpl(text: String): Int {
        val v = durationMinutes(text) // どの書き方でも DUR_MAX を超える値は durationMinutes の中で RANGE にしている
        return v.toInt()
    }

    /** 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。 */
    @JvmStatic
    fun format(minutes: Long, style: Int): String {
        try {
            return formatImpl(minutes, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_FORMAT, arrayOf<Any?>(minutes, style))
        }
    }

    private fun formatImpl(minutes: Long, style: Int): String {
        if (style < 0 || style > 3) throw HikariKitError.invalidMsg("書き方の番号が不正です", ComErrorCodes.BAD_ENUM)
        if (minutes < 0 || minutes > DUR_MAX) throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE)
        val h = minutes / 60
        val m = minutes % 60
        return when (style) {
            0 -> h.toString() + ":" + TimeText.pad2(m)
            1 -> TimeText.pad2(h) + ":" + TimeText.pad2(m)
            2 -> "${h}時間${m}分"
            else -> if (h == 0L) "${m}分" else if (m == 0L) "${h}時間" else "${h}時間${m}分"
        }
    }

    /** 分を小数の時間にする（例: 465 分 → `7.75`）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）。 */
    @JvmStatic
    fun toDecimal(minutes: Long, digits: Int, mode: Int): String {
        try {
            return toDecimalImpl(minutes, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_TO_DECIMAL, arrayOf<Any?>(minutes, digits, mode))
        }
    }

    private fun toDecimalImpl(minutes: Long, digits: Int, mode: Int): String {
        Num.checkRoundMode(mode)
        if (digits < 0 || digits > 4) throw HikariKitError.invalidMsg("桁数は 0〜4 です", TimeErrorCodes.BAD_DECIMAL_DIGITS)
        if (minutes < 0 || minutes > DUR_MAX) throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE)
        val d = pow10(digits)
        val v = Num.roundDiv(minutes * d, 60L, mode)
        if (digits == 0) return v.toString()
        val f = (v % d).toString()
        return (v / d).toString() + "." + "0".repeat(digits - f.length) + f
    }

    /** 小数の時間（`7.75`。全角数字も読む）を分にする。小数点以下は 4 桁まで。 */
    @JvmStatic
    fun fromDecimal(text: String, mode: Int): Int {
        try {
            return fromDecimalImpl(text, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_FROM_DECIMAL, arrayOf<Any?>(text, mode))
        }
    }

    private fun fromDecimalImpl(text: String, mode: Int): Int {
        Num.checkRoundMode(mode)
        val s = TimeText.readText(text)
        val dotAt = s.indexOf('.')
        val ip = if (dotAt >= 0) s.substring(0, dotAt) else s
        val fp = if (dotAt >= 0) s.substring(dotAt + 1) else ""
        val dot = dotAt >= 0
        if (!TimeText.digits(ip) || (dot && !TimeText.digits(fp))) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
        if (fp.length > 4) throw HikariKitError.invalidMsg("小数点以下は 4 桁までです", BizcoreErrorCodes.TOO_MANY_DECIMALS)
        if (ip.length > 5) throw HikariKitError.range("時間が大きすぎます", TimeErrorCodes.DURATION_OUT_OF_RANGE)
        val d = pow10(fp.length)
        val v = Num.roundDiv((ip.toLong() * d + (if (dot) fp.toLong() else 0L)) * 60, d, mode)
        return v.toInt()
    }

    /** `H:MM:SS` を秒にする（全角数字も読む）。読めない形は PARSE、分・秒が 60 以上は INVALID。 */
    @JvmStatic
    fun hmsToSeconds(text: String): Int {
        try {
            return hmsToSecondsImpl(text)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_HMS_TO_SECONDS, arrayOf<Any?>(text))
        }
    }

    private fun hmsToSecondsImpl(text: String): Int {
        val s = TimeText.readText(text)
        val c1 = s.indexOf(':')
        val c2 = if (c1 >= 0) s.indexOf(':', c1 + 1) else -1
        if (c1 < 0 || c2 < 0 || s.indexOf(':', c2 + 1) >= 0) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
        val h = s.substring(0, c1)
        val m = s.substring(c1 + 1, c2)
        val sec = s.substring(c2 + 1)
        if (!(h.length in 1..5 && TimeText.digits(h) && m.length == 2 && TimeText.digits(m) && sec.length == 2 && TimeText.digits(sec))) {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
        }
        val mi = m.toInt()
        val se = sec.toInt()
        if (mi > 59 || se > 59) throw HikariKitError.invalidMsg("分・秒は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59)
        return (h.toLong() * 3600 + mi * 60L + se).toInt()
    }

    /** 秒を `H:MM:SS` にする。0〜359,999,999 秒の外は RANGE。 */
    @JvmStatic
    fun secondsToHms(seconds: Long): String {
        try {
            return secondsToHmsImpl(seconds)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_SECONDS_TO_HMS, arrayOf<Any?>(seconds))
        }
    }

    private fun secondsToHmsImpl(seconds: Long): String {
        if (seconds < 0 || seconds > SEC_MAX) throw HikariKitError.range("秒は 0〜359999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE)
        return (seconds / 3600).toString() + ":" + TimeText.pad2(seconds / 60 % 60) + ":" + TimeText.pad2(seconds % 60)
    }

    /** 分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。 */
    @JvmStatic
    fun roundMinutes(minutes: Long, unit: Int, mode: Int): Long {
        try {
            return roundMinutesImpl(minutes, unit, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DURATION_ROUND_MINUTES, arrayOf<Any?>(minutes, unit, mode))
        }
    }

    private fun roundMinutesImpl(minutes: Long, unit: Int, mode: Int): Long {
        Num.checkRoundMode(mode)
        if (unit < 1 || unit > 1440) throw HikariKitError.invalidMsg("単位は 1〜1440 分です", TimeErrorCodes.BAD_ROUND_UNIT)
        if (minutes < 0 || minutes > DUR_MAX) throw HikariKitError.range("分は 0〜5999999 です", TimeErrorCodes.DURATION_OUT_OF_RANGE)
        return Num.roundDiv(minutes, unit.toLong(), mode) * unit
    }
}
