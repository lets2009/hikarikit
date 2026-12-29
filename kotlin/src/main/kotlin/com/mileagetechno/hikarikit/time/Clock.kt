package com.mileagetechno.hikarikit.time

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。関数 id `time.clock.*`。 */
object Clock {
    /** 時刻の上限（47:59 を 0:00 からの分で）。勤怠など他のモジュールが使う内部の値。 */
    const val CLOCK_MAX = 2879

    /** addMinutes の分の絶対値の上限（超えたら RANGE） */
    private const val ADD_LIMIT = 10000000L

    /** `HH:MM`（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は INVALID、時が 48 以上は RANGE。（内部用。勤怠が使う） */
    @JvmStatic
    fun clockMinutes(text: String): Int {
        if (text.length != 5 || text[2] != ':' || !TimeText.digits(text.substring(0, 2)) || !TimeText.digits(text.substring(3))) {
            throw HikariKitError.invalidMsg("HH:MM の形ではありません", TimeErrorCodes.CLOCK_FORMAT)
        }
        val h = text.substring(0, 2).toInt()
        val m = text.substring(3).toInt()
        if (m > 59) throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59)
        if (h > 47) throw HikariKitError.range("時は 00〜47 です", TimeErrorCodes.CLOCK_HOUR_OUT_OF_RANGE)
        return h * 60 + m
    }

    /** 0:00 からの分 → `HH:MM`（内部用。勤怠が使う） */
    @JvmStatic
    fun formatClock(t: Int): String = TimeText.pad2(t / 60) + ":" + TimeText.pad2(t % 60)

    /**
     * 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を `HH:MM` にする。
     * 読めない形は PARSE、分が 60 以上は INVALID、時が 48 以上は RANGE。午前・午後は 0〜11 時。
     */
    @JvmStatic
    fun parse(text: String): String {
        try {
            return parseImpl(text)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_PARSE, arrayOf<Any?>(text))
        }
    }

    private fun parseImpl(text: String): String {
        var s = TimeText.readText(text)
        var ampm = -1
        if (s.startsWith("午前")) {
            ampm = 0
            s = s.substring(2)
        } else if (s.startsWith("午後")) {
            ampm = 1
            s = s.substring(2)
        }
        var hh: Int
        val m: Int
        val colon = s.indexOf(':')
        val jiPos = s.indexOf('時')
        if (colon >= 0) {
            val h = s.substring(0, colon)
            val mm = s.substring(colon + 1)
            if (!(h.length in 1..2 && TimeText.digits(h) && mm.length == 2 && TimeText.digits(mm))) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
            hh = h.toInt()
            m = mm.toInt()
        } else if (jiPos >= 0) {
            val h = s.substring(0, jiPos)
            val rest = s.substring(jiPos + 1)
            if (!(h.length in 1..2 && TimeText.digits(h))) throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
            hh = h.toInt()
            m = if (rest.isEmpty()) {
                0
            } else if (rest == "半") {
                30
            } else if (rest.endsWith("分") && rest.length - 1 in 1..2 && TimeText.digits(rest.substring(0, rest.length - 1))) {
                rest.substring(0, rest.length - 1).toInt()
            } else {
                throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
            }
        } else if (s.length == 4 && TimeText.digits(s) && ampm < 0) {
            hh = s.substring(0, 2).toInt()
            m = s.substring(2).toInt()
        } else {
            throw HikariKitError.parse("読み取れません", null, TimeErrorCodes.UNREADABLE)
        }
        if (m > 59) throw HikariKitError.invalidMsg("分は 00〜59 です", TimeErrorCodes.MINUTE_OVER_59)
        if (ampm >= 0) {
            if (hh > 11) throw HikariKitError.invalidMsg("午前・午後は 0〜11 時です", TimeErrorCodes.BAD_AMPM_HOUR)
            hh += 12 * ampm
        } else if (hh > 47) {
            throw HikariKitError.range("時は 00〜47 です", TimeErrorCodes.CLOCK_HOUR_OUT_OF_RANGE)
        }
        return formatClock(hh * 60 + m)
    }

    /** 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。 */
    @JvmStatic
    fun format(time: String, style: Int): String {
        try {
            return formatImpl(time, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_FORMAT, arrayOf<Any?>(time, style))
        }
    }

    private fun formatImpl(time: String, style: Int): String {
        if (style < 0 || style > 4) throw HikariKitError.invalidMsg("書き方の番号が不正です", ComErrorCodes.BAD_ENUM)
        val t = clockMinutes(time)
        val h = t / 60
        val m = t % 60
        return when (style) {
            0 -> TimeText.pad2(h) + ":" + TimeText.pad2(m)
            1 -> h.toString() + ":" + TimeText.pad2(m)
            2 -> "${h}時${m}分"
            3 -> if (m == 0) "${h}時" else if (m == 30) "${h}時半" else "${h}時${m}分"
            else -> {
                if (h >= 24) throw HikariKitError.range("午前・午後は 24 時未満だけです", TimeErrorCodes.AMPM_NOT_ALLOWED)
                (if (h < 12) "午前" else "午後") + (h % 12) + "時" + m + "分"
            }
        }
    }

    /** 時刻を 0:00 からの分にする（00:00〜47:59）。 */
    @JvmStatic
    fun toMinutes(time: String): Int = try {
        toMinutesImpl(time)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_TO_MINUTES, arrayOf<Any?>(time))
    }

    private fun toMinutesImpl(time: String): Int = clockMinutes(time)

    /** 0:00 からの分（0〜2879）を時刻にする。外は RANGE。 */
    @JvmStatic
    fun fromMinutes(minutes: Long): String {
        try {
            return fromMinutesImpl(minutes)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_FROM_MINUTES, arrayOf<Any?>(minutes))
        }
    }

    private fun fromMinutesImpl(minutes: Long): String {
        if (minutes < 0 || minutes > CLOCK_MAX) throw HikariKitError.range("分は 0〜2879 です", TimeErrorCodes.CLOCK_RESULT_OUT_OF_RANGE)
        return formatClock(minutes.toInt())
    }

    /** 2 つの時刻の間の分。overnight が false で終了が前なら INVALID、true なら翌日とみなす。 */
    @JvmStatic
    fun diffMinutes(fromTime: String, toTime: String, overnight: Boolean): Int {
        try {
            return diffMinutesImpl(fromTime, toTime, overnight)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_DIFF_MINUTES, arrayOf<Any?>(fromTime, toTime, overnight))
        }
    }

    private fun diffMinutesImpl(fromTime: String, toTime: String, overnight: Boolean): Int {
        val x = clockMinutes(fromTime)
        val y = clockMinutes(toTime)
        if (y < x) {
            if (!overnight) throw HikariKitError.invalidMsg("終了が開始より前です", TimeErrorCodes.TIME_PERIOD_REVERSED)
            return y + 1440 - x
        }
        return y - x
    }

    /** 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら RANGE。 */
    @JvmStatic
    fun addMinutes(time: String, minutes: Long): String {
        try {
            return addMinutesImpl(time, minutes)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_ADD_MINUTES, arrayOf<Any?>(time, minutes))
        }
    }

    private fun addMinutesImpl(time: String, minutes: Long): String {
        val t = clockMinutes(time)
        if (minutes > ADD_LIMIT || minutes < -ADD_LIMIT) throw HikariKitError.range("分が大きすぎます", TimeErrorCodes.ADD_MINUTES_TOO_LARGE)
        val r = t + minutes
        if (r < 0 || r > CLOCK_MAX) throw HikariKitError.range("結果が 00:00〜47:59 の外です", TimeErrorCodes.CLOCK_RESULT_OUT_OF_RANGE)
        return formatClock(r.toInt())
    }

    /** 2 つの時間帯の重なる分。開始が終了より後なら INVALID。 */
    @JvmStatic
    fun overlapMinutes(aFrom: String, aTo: String, bFrom: String, bTo: String): Int {
        try {
            return overlapMinutesImpl(aFrom, aTo, bFrom, bTo)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_CLOCK_OVERLAP_MINUTES, arrayOf<Any?>(aFrom, aTo, bFrom, bTo))
        }
    }

    private fun overlapMinutesImpl(aFrom: String, aTo: String, bFrom: String, bTo: String): Int {
        val x1 = clockMinutes(aFrom)
        val x2 = clockMinutes(aTo)
        val y1 = clockMinutes(bFrom)
        val y2 = clockMinutes(bTo)
        if (x1 > x2 || y1 > y2) throw HikariKitError.invalidMsg("開始が終了より後です", TimeErrorCodes.TIME_PERIOD_REVERSED)
        return maxOf(0, minOf(x2, y2) - maxOf(x1, y1))
    }
}
