package com.mileagetechno.hikarikit.time

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.datescalc.DateCore

/** 日時（`YYYY-MM-DD HH:MM`）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。関数 id `time.datetime.*`。 */
object DateTime {
    /** addMinutes の分の絶対値の上限（超えたら RANGE） */
    private const val ADD_LIMIT = 10000000000L

    /** `YYYY-MM-DD HH:MM`（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは INVALID。 */
    private fun parseDt(s: String): Long {
        // Python の len は文字（コードポイント）数。サロゲートペアを含む文字列も同じ数え方にする
        if (s.codePointCount(0, s.length) != 16) {
            throw HikariKitError.invalidMsg("YYYY-MM-DD HH:MM の形ではありません", TimeErrorCodes.DATETIME_FORMAT)
        }
        val d10 = s.offsetByCodePoints(0, 10)
        val tail = s.substring(d10)
        if (tail.length != 6 || tail[0] != ' ' || tail[3] != ':' || !TimeText.digits(tail.substring(1, 3)) || !TimeText.digits(tail.substring(4))) {
            throw HikariKitError.invalidMsg("YYYY-MM-DD HH:MM の形ではありません", TimeErrorCodes.DATETIME_FORMAT)
        }
        val n = DateCore.parseIso(s.substring(0, d10)).toLong()
        val h = tail.substring(1, 3).toInt()
        val m = tail.substring(4).toInt()
        if (h > 23 || m > 59) throw HikariKitError.invalidMsg("時刻が不正です", TimeErrorCodes.BAD_DATETIME_TIME)
        return n * 1440 + h * 60 + m
    }

    /** 日時に分（負も可）を足す。範囲（0001-01-01 00:00〜9999-12-31 23:59）の外、または分の絶対値が 10^10 を超えたら RANGE。 */
    @JvmStatic
    fun addMinutes(datetimeText: String, minutes: Long): String {
        try {
            return addMinutesImpl(datetimeText, minutes)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DATETIME_ADD_MINUTES, arrayOf<Any?>(datetimeText, minutes))
        }
    }

    private fun addMinutesImpl(datetimeText: String, minutes: Long): String {
        var t = parseDt(datetimeText)
        if (minutes > ADD_LIMIT || minutes < -ADD_LIMIT) throw HikariKitError.range("分が大きすぎます", TimeErrorCodes.ADD_MINUTES_TOO_LARGE)
        t += minutes
        val n = Math.floorDiv(t, 1440L)
        val hm = Math.floorMod(t, 1440L)
        if (n < DateCore.MIN_ORD || n > DateCore.MAX_ORD) throw HikariKitError.range("日時が範囲の外です", TimeErrorCodes.DATETIME_OUT_OF_RANGE)
        return DateCore.fmtDate(n.toInt()) + " " + TimeText.pad2(hm / 60) + ":" + TimeText.pad2(hm % 60)
    }

    /** 2 つの日時の間の分（終了 − 開始。終了が前なら負）。 */
    @JvmStatic
    fun diffMinutes(fromDatetime: String, toDatetime: String): Long {
        try {
            return diffMinutesImpl(fromDatetime, toDatetime)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TimeErrorCodes.LOOK_DATETIME_DIFF_MINUTES, arrayOf<Any?>(fromDatetime, toDatetime))
        }
    }

    private fun diffMinutesImpl(fromDatetime: String, toDatetime: String): Long {
        val a = parseDt(fromDatetime)
        val b = parseDt(toDatetime)
        return b - a
    }
}
