package com.mileagetechno.hikarikit.datesterms

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.datescalc.DateCore
import java.time.LocalDate

/**
 * 契約の期間・更新・通知（関数 id `dates.terms.*` のうち契約）。期間 term は `1年`・`6か月`・`90日`・
 * `2週間`・`1年6か月` など。firstDay（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
 */
object Contract {
    private const val KA = "かヶケカヵ箇"

    /** 期間の読み取り結果（月か日・数） */
    private class Period(val months: Boolean, val n: Long)

    /**
     * `90日`・`90d`・`3か月`・`3m`・`1年`・`1年6か月`・`2週間`・`1週間3日` など。
     * 月の仲間（年・月）と日の仲間（週・日）を混ぜると PARSE。0 は INVALID。
     */
    private fun parsePeriod(text: String): Period {
        val s = TermsUtil.squash(text)
        if (s.isEmpty()) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        var i = 0
        var hasM = false
        var hasD = false
        var months = 0L
        var days = 0L
        var lastM = -1
        var lastD = -1
        while (i < s.length) {
            if (!TermsUtil.isDigitAt(s, i)) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
            val vj = TermsUtil.digitsAt(s, i, 7)
            val v = vj.first
            var j = vj.second
            if (j >= s.length) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
            val grpM: Boolean
            val rank: Int
            val mult: Long
            val c = s[j]
            if (c == '年' || c == 'y') {
                grpM = true
                rank = 0
                mult = 12
                j += 1
            } else if (KA.indexOf(c) >= 0 && s.startsWith("月", j + 1)) {
                grpM = true
                rank = 1
                mult = 1
                j += 2
            } else if (c == '月' || c == 'm') {
                grpM = true
                rank = 1
                mult = 1
                j += 1
            } else if (s.startsWith("週間", j)) {
                grpM = false
                rank = 0
                mult = 7
                j += 2
            } else if (c == '週' || c == 'w') {
                grpM = false
                rank = 0
                mult = 7
                j += 1
            } else if (c == '日' || c == 'd') {
                grpM = false
                rank = 1
                mult = 1
                j += 1
            } else {
                throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
            }
            if (rank <= (if (grpM) lastM else lastD)) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
            if (grpM) lastM = rank else lastD = rank
            if (j < s.length && s[j] == '間' && !(rank == 0 && !grpM)) j += 1
            if (grpM) {
                hasM = true
                months += v * mult
            } else {
                hasD = true
                days += v * mult
            }
            i = j
        }
        if (hasM && hasD) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        if (hasM) {
            if (months == 0L) throw HikariKitError.invalidMsg("期間が 0 です", DatesTermsErrorCodes.BAD_TERM_LENGTH)
            if (months > TermsUtil.TERM_MONTHS_MAX) throw HikariKitError.range("期間が長すぎます", DatesTermsErrorCodes.TERM_TOO_LONG)
            return Period(true, months)
        }
        if (days == 0L) throw HikariKitError.invalidMsg("期間が 0 です", DatesTermsErrorCodes.BAD_TERM_LENGTH)
        if (days > TermsUtil.TERM_DAYS_MAX) throw HikariKitError.range("期間が長すぎます", DatesTermsErrorCodes.TERM_TOO_LONG)
        return Period(false, days)
    }

    private fun periodEnd(base: Int, p: Period): Int = periodEnd(base, p.months, p.n)

    /**
     * 期間の満了日（通日）。months が true なら n か月、false なら n 日（内部用。勤怠の年次有給休暇の付与日が使う）。
     * 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
     */
    @JvmStatic
    fun periodEnd(base: Int, months: Boolean, n: Long): Int {
        if (!months) return DateCore.chk(base.toLong() + n - 1)
        val v = DateCore.fromOrd(base)
        val y2 = DateCore.ymAdd(v[0], v[1], n)
        if (v[2] <= DateCore.dim(y2[0], y2[1])) return DateCore.toOrd(y2[0], y2[1], v[2]) - 1
        return DateCore.toOrd(y2[0], y2[1], DateCore.dim(y2[0], y2[1]))
    }

    private fun needFirstDay(firstDay: Int) = TermsUtil.needEnum(firstDay.toLong(), 0, 1)

    /** 期間の起算日（初日を入れるなら開始日、入れないなら翌日） */
    private fun firstBase(start: Int, firstDay: Int): Int = if (firstDay == 0) start else DateCore.chk(start.toLong() + 1)

    /** 開始日 start から期間 term の契約が満了する日。 */
    @JvmStatic
    fun contractEnd(start: LocalDate, term: String, firstDay: Int): LocalDate {
        try {
            return contractEndImpl(start, term, firstDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CONTRACT_END, arrayOf<Any?>(start, term, firstDay))
        }
    }

    private fun contractEndImpl(start: LocalDate, term: String, firstDay: Int): LocalDate {
        needFirstDay(firstDay)
        val p = parsePeriod(term)
        return DateCore.dateOf(periodEnd(firstBase(DateCore.ordOf(start), firstDay), p).toLong())
    }

    /** 引渡日 delivery の翌日から数えた保証期間の満了日。 */
    @JvmStatic
    fun warrantyEnd(delivery: LocalDate, term: String): LocalDate {
        try {
            return warrantyEndImpl(delivery, term)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_WARRANTY_END, arrayOf<Any?>(delivery, term))
        }
    }

    private fun warrantyEndImpl(delivery: LocalDate, term: String): LocalDate {
        val p = parsePeriod(term)
        return DateCore.dateOf(periodEnd(DateCore.chk(DateCore.ordOf(delivery).toLong() + 1), p).toLong())
    }

    /** 更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。 */
    @JvmStatic
    fun renewalEnd(start: LocalDate, term: String, n: Int, firstDay: Int): LocalDate {
        try {
            return renewalEndImpl(start, term, n, firstDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_RENEWAL_END, arrayOf<Any?>(start, term, n, firstDay))
        }
    }

    private fun renewalEndImpl(start: LocalDate, term: String, n: Int, firstDay: Int): LocalDate {
        needFirstDay(firstDay)
        val p = parsePeriod(term)
        if (n < 0) throw HikariKitError.invalidMsg("更新の回数が負です", DatesTermsErrorCodes.BAD_COUNT)
        if (n > TermsUtil.RENEW_LIMIT) throw HikariKitError.range("更新の回数は 10000 までです", DatesTermsErrorCodes.TOO_MANY_RENEWALS)
        var e = periodEnd(firstBase(DateCore.ordOf(start), firstDay), p)
        for (i in 0 until n) e = periodEnd(DateCore.chk(e.toLong() + 1), p)
        return DateCore.dateOf(e.toLong())
    }

    /** 日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら INVALID。 */
    @JvmStatic
    fun currentTerm(start: LocalDate, term: String, on: LocalDate, firstDay: Int): List<LocalDate> {
        try {
            return currentTermImpl(start, term, on, firstDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CURRENT_TERM, arrayOf<Any?>(start, term, on, firstDay))
        }
    }

    private fun currentTermImpl(start: LocalDate, term: String, on: LocalDate, firstDay: Int): List<LocalDate> {
        needFirstDay(firstDay)
        val p = parsePeriod(term)
        val s = DateCore.ordOf(start)
        val o = DateCore.ordOf(on)
        val base = firstBase(s, firstDay)
        if (o < s) throw HikariKitError.invalidMsg("調べる日が開始日より前です", DatesTermsErrorCodes.ON_BEFORE_START)
        var frm = s
        var e = periodEnd(base, p)
        var cnt = 0
        while (e < o) {
            frm = DateCore.chk(e.toLong() + 1)
            e = periodEnd(frm, p)
            cnt++
            if (cnt > TermsUtil.RENEW_LIMIT) throw HikariKitError.range("更新の回数が 10000 を超えます", DatesTermsErrorCodes.TOO_MANY_RENEWALS)
        }
        return listOf(DateCore.dateOf(frm.toLong()), DateCore.dateOf(e.toLong()))
    }

    /**
     * 基準の日 base（満了日など）から notice（`60日`・`3か月`）さかのぼった通知の期限。
     * endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
     */
    @JvmStatic
    fun noticeDeadline(base: LocalDate, notice: String, endMode: Int, calendar: String, adjust: Int): LocalDate {
        try {
            return noticeDeadlineImpl(base, notice, endMode, calendar, adjust)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_NOTICE_DEADLINE, arrayOf<Any?>(base, notice, endMode, calendar, adjust))
        }
    }

    private fun noticeDeadlineImpl(base: LocalDate, notice: String, endMode: Int, calendar: String, adjust: Int): LocalDate {
        TermsUtil.needEnum(endMode.toLong(), 0, 2)
        TermsUtil.needEnum(adjust.toLong(), 0, 4)
        val p = parsePeriod(notice)
        val cal = TermsUtil.parseCalendar(calendar)
        val b = DateCore.ordOf(base)
        val d = if (!p.months) DateCore.chk(b.toLong() - p.n) else TermsUtil.addMonthsOrd(b, -p.n, endMode)
        return DateCore.dateOf(TermsUtil.adjustDay(cal, d, adjust).toLong())
    }
}
