package com.mileagetechno.hikarikit.time

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.datescalc.DateCore

/** 日時（`YYYY-MM-DD HH:MM`）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。関数 id `time.datetime.*`。 */
object DateTime {
    /** addMinutes の分の絶対値の上限（超えたら RANGE） */
    private const val ADD_LIMIT = 10000000000L

    /** `YYYY-MM-DD HH:MM`（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは INVALID。 */
    private fun parseDt(s: String): Long {
        if (s.length != 16 || s[10] != ' ' || s[13] != ':' || !TimeText.digits(s.substring(11, 13)) || !TimeText.digits(s.substring(14))) {
            throw HikariKitError.invalidMsg("YYYY-MM-DD HH:MM の形ではありません")
        }
        val n = DateCore.parseIso(s.substring(0, 10)).toLong()
        val h = s.substring(11, 13).toInt()
        val m = s.substring(14).toInt()
        if (h > 23 || m > 59) throw HikariKitError.invalidMsg("時刻が不正です")
        return n * 1440 + h * 60 + m
    }

    /** 日時に分（負も可）を足す。範囲（0001-01-01 00:00〜9999-12-31 23:59）の外、または分の絶対値が 10^10 を超えたら RANGE。 */
    @JvmStatic
    fun addMinutes(datetimeText: String, minutes: Long): String {
        var t = parseDt(datetimeText)
        if (minutes > ADD_LIMIT || minutes < -ADD_LIMIT) throw HikariKitError.range("分が大きすぎます")
        t += minutes
        val n = Math.floorDiv(t, 1440L)
        val hm = Math.floorMod(t, 1440L)
        if (n < DateCore.MIN_ORD || n > DateCore.MAX_ORD) throw HikariKitError.range("日時が範囲の外です")
        return DateCore.fmtDate(n.toInt()) + " " + TimeText.pad2(hm / 60) + ":" + TimeText.pad2(hm % 60)
    }

    /** 2 つの日時の間の分（終了 − 開始。終了が前なら負）。 */
    @JvmStatic
    fun diffMinutes(fromDatetime: String, toDatetime: String): Long {
        val a = parseDt(fromDatetime)
        val b = parseDt(toDatetime)
        return b - a
    }
}
