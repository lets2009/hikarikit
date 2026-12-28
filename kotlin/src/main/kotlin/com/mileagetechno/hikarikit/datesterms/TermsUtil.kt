package com.mileagetechno.hikarikit.datesterms

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Table
import com.mileagetechno.hikarikit.datescalc.DateCalc
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal

/**
 * 締め・支払い・契約の内部の部品（外に公開しない）。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
 * 会社のカレンダーは [CompanyCalendar]（datescalendar）の内部の部品（定義の読み取り・営業日の判定・次の営業日）を使う。
 */
internal object TermsUtil {
    /** 一覧の要素の上限 */
    const val LIST_LIMIT = 3700

    /** 月の一覧の上限（100 年） */
    const val MONTH_LIMIT = 1200

    /** 更新の回数の上限 */
    const val RENEW_LIMIT = 10000

    /** 期間の上限（1,000 年） */
    const val TERM_MONTHS_MAX = 12000L
    const val TERM_DAYS_MAX = 3660000L
    const val SITE_DAYS_MAX = 3650L
    const val SITE_MONTHS_MAX = 120L

    private fun ws(c: Char): Boolean = c == ' ' || c == '\t' || c == '\r' || c == '\n'

    /** 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。 */
    fun squash(text: String): String {
        val s = Table.fullwidthAsciiToHalf(text)
        val sb = StringBuilder(s.length)
        for (c in s) if (!ws(c)) sb.append(c)
        return sb.toString()
    }

    fun isDigitAt(s: String, i: Int): Boolean = i < s.length && s[i] in '0'..'9'

    /** s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは PARSE。 */
    fun digitsAt(s: String, i: Int, maxlen: Int): Pair<Long, Int> {
        var j = i
        while (j < s.length && s[j] in '0'..'9') j++
        if (j == i || j - i > maxlen) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        return Pair(s.substring(i, j).toLong(), j)
    }

    /** y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日 */
    fun closeOf(y: Int, m: Int, c: Int): Int {
        val dm = DateCore.dim(y, m)
        return DateCore.toOrd(y, m, if (c == 0 || c >= dm) dm else c)
    }

    /** n 日を含む締めの期間の締め日（通日） */
    fun closingOrd(n: Int, c: Int): Int {
        val v = DateCore.fromOrd(n)
        val e = closeOf(v[0], v[1], c)
        if (n <= e) return e
        val y2 = DateCore.ymAdd(v[0], v[1], 1)
        return closeOf(y2[0], y2[1], c)
    }

    /** 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4） */
    fun needEnum(value: Long, lo: Int, hi: Int) {
        if (value < lo || value > hi) throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    /** 通日に月を足す（mode 0 丸める・1 あふれる・2 月末を保つ）。datescalc の公開の API を通す。 */
    fun addMonthsOrd(n: Int, k: Long, mode: Int): Int {
        if (k > Int.MAX_VALUE || k < Int.MIN_VALUE) throw DateCore.rangeError()
        return DateCore.ordOf(DateCalc.addMonths(DateCore.dateOf(n.toLong()), k.toInt(), mode))
    }

    fun parseCalendar(text: String): Cal = CompanyCalendar.parseCalendar(text)

    fun isBd(cal: Cal, n: Int): Boolean = CompanyCalendar.isBd(cal, n)

    /**
     * 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
     * 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。
     */
    fun adjustDay(cal: Cal, n: Int, mode: Int): Int {
        if (mode == 0 || isBd(cal, n)) return n
        if (mode == 1) return CompanyCalendar.step(cal, n, 1)
        if (mode == 2) return CompanyCalendar.step(cal, n, -1)
        val ym = DateCore.fromOrd(n)
        if (mode == 3) {
            val f = CompanyCalendar.step(cal, n, 1)
            val fv = DateCore.fromOrd(f)
            return if (fv[0] == ym[0] && fv[1] == ym[1]) f else CompanyCalendar.step(cal, n, -1)
        }
        val p = CompanyCalendar.step(cal, n, -1)
        val pv = DateCore.fromOrd(p)
        return if (pv[0] == ym[0] && pv[1] == ym[1]) p else CompanyCalendar.step(cal, n, 1)
    }
}
