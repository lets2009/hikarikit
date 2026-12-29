package com.mileagetechno.hikarikit.datesterms

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Spec
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.datescalc.DateCore
import java.time.LocalDate

/**
 * 締めと支払い（関数 id `dates.terms.*` のうち締め・支払日・サイト）。
 * 締め日 closingDay は 0〜31（0 と 31 は月末）。カレンダー calendar は会社のカレンダーの定義の文字列（空文字は全部の日が営業日）。
 * 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。
 * 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
 */
object Terms {
    // 文字列の == を並べると Kotlin が文字列の switch にして、あり得ない分岐を作るので、集合で調べる
    private val DAY_UNITS: Set<String> = hashSetOf("日", "d", "日間")
    private val MONTH_UNITS: Set<String> = hashSetOf("m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月")
    /** close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（0 なら days 形式ではない。days は 1 以上） */
    internal class TermsRule(val close: Int, val after: Int, val pay: Int, val days: Int) {
        fun spec(): String =
            if (days != 0) "close=$close;days=$days" else "close=$close;after=$after;pay=$pay"

        fun japanese(): String {
            val c = if (close == 0) "月末" else "${close}日"
            if (days != 0) return c + "締め" + days + "日後払い"
            val p = if (pay == 0) "末" else "${pay}日"
            val names = arrayOf("当月", "翌月", "翌々月")
            val a = if (after <= 2) names[after] else "${after}か月後の"
            return c + "締め" + a + p + "払い"
        }
    }

    private fun day31(v: Long): Int = if (v == 31L) 0 else v.toInt()

    private fun specTerms(text: String): TermsRule {
        val spec = Spec.parse(text, "close", "after", "pay", "days")
        val close = Spec.specInt(spec, "close", 0L, 31L)
        if (spec.containsKey("days")) {
            if (spec.containsKey("after")) throw HikariKitError.invalid("after", "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED)
            if (spec.containsKey("pay")) throw HikariKitError.invalid("pay", "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED)
            return TermsRule(day31(close), 0, 0, Spec.specInt(spec, "days", 1L, TermsUtil.SITE_DAYS_MAX).toInt())
        }
        val after = Spec.specInt(spec, "after", 0L, 120L)
        val pay = Spec.specInt(spec, "pay", 0L, 31L)
        return TermsRule(day31(close), after.toInt(), day31(pay), 0)
    }

    private const val KA = "かヶケカヵ箇"
    private val PAY_SUFFIX = arrayOf("", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込")

    private fun isPaySuffix(rest: String): Boolean = PAY_SUFFIX.contains(rest)

    /** `月末日` `月末` `末日` `末` `N日` を読む → (日・0 は月末, 次の位置)。読めなければ null。 */
    private fun dayAt(s: String, i: Int): IntArray? {
        for (w in arrayOf("月末日", "月末", "末日", "末")) {
            if (s.startsWith(w, i)) return intArrayOf(0, i + w.length)
        }
        if (TermsUtil.isDigitAt(s, i)) {
            val nj = TermsUtil.digitsAt(s, i, 3)
            val j = nj.second
            if (j < s.length && s[j] == '日') {
                val n = nj.first
                if (n < 1 || n > 31) throw HikariKitError.invalidMsg("日は 1〜31 です", DatesTermsErrorCodes.BAD_CLOSING_DAY)
                return intArrayOf(day31(n), j + 1)
            }
        }
        return null
    }

    private fun phrasePay(s: String, i: Int, close: Int, after: Int): TermsRule {
        val got = dayAt(s, i) ?: throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        if (!isPaySuffix(s.substring(got[1]))) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        return TermsRule(close, after, got[0], 0)
    }

    private fun phraseTerms(text: String): TermsRule {
        var s = TermsUtil.squash(text).replace("〆", "締め")
        if (s.startsWith("毎月")) s = s.substring(2)
        val got = dayAt(s, 0) ?: throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        val close = got[0]
        var i = got[1]
        if (s.startsWith("締め", i)) {
            i += 2
        } else if (s.startsWith("締", i)) {
            i += 1
        } else {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        }
        // N日後払い・N日サイト
        if (TermsUtil.isDigitAt(s, i)) {
            val nj = TermsUtil.digitsAt(s, i, 4)
            val n = nj.first
            var j = nj.second
            if (j < s.length && s[j] == '日' && (s.startsWith("後", j + 1) || s.startsWith("サイト", j + 1))) {
                if (n < 1 || n > TermsUtil.SITE_DAYS_MAX) throw HikariKitError.invalidMsg("日数は 1〜3650 です", DatesTermsErrorCodes.BAD_TERM_LENGTH)
                j = if (s.startsWith("後", j + 1)) j + 2 else j + 4
                if (!isPaySuffix(s.substring(j))) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
                return TermsRule(close, 0, 0, n.toInt())
            }
            if (j < s.length && KA.indexOf(s[j]) >= 0 && s.startsWith("月後", j + 1)) {
                if (n < 1 || n > 120) throw HikariKitError.invalidMsg("月数は 1〜120 です", DatesTermsErrorCodes.BAD_TERM_LENGTH)
                val after = n.toInt()
                i = j + 3
                if (s.startsWith("の", i)) i += 1
                return phrasePay(s, i, close, after)
            }
        }
        val ws = arrayOf("翌々月", "翌翌月", "翌月", "当月")
        val aft = intArrayOf(2, 2, 1, 0)
        for (k in ws.indices) {
            if (s.startsWith(ws[k], i)) return phrasePay(s, i + ws[k].length, close, aft[k])
        }
        throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
    }

    /** 締めと支払いの書き方（日本語か `close=…;after=…;pay=…` の spec）を読む。 */
    internal fun readTerms(text: String): TermsRule = if (text.indexOf('=') >= 0) specTerms(text) else phraseTerms(text)

    private fun needClose(c: Long) {
        if (c < 0 || c > 31) throw HikariKitError.invalidMsg("締め日は 0〜31 です（0 と 31 は月末）", DatesTermsErrorCodes.BAD_CLOSING_DAY)
    }

    /** y 年 m 月の締めの期間の初日（前の月の締め日の翌日） */
    private fun prevCloseNextDay(y: Int, m: Int, c: Int): Int {
        if (y == 1 && m == 1) {
            if (c == 0 || c >= 31) return 1
            throw HikariKitError.range("0001-01 より前の締め日は扱えません", DateErrorCodes.DATE_OUT_OF_RANGE)
        }
        val p = DateCore.ymAdd(y, m, -1)
        return TermsUtil.closeOf(p[0], p[1], c) + 1
    }

    internal fun payOrd(n: Int, t: TermsRule): Int {
        val e = TermsUtil.closingOrd(n, t.close)
        if (t.days != 0) return DateCore.chk(e.toLong() + t.days)
        val v = DateCore.fromOrd(e)
        val y2 = DateCore.ymAdd(v[0], v[1], t.after.toLong())
        return TermsUtil.closeOf(y2[0], y2[1], t.pay)
    }

    private fun needNaming(c: Int, naming: Int) {
        // 期間の始まりの月で名づけるのは締め日 0〜28 だけ
        if (naming == 1 && c > 28) throw HikariKitError.invalidMsg("期間の始まりの月で名づけるのは締め日 0〜28 だけです", DatesTermsErrorCodes.NAMING_CLOSING_DAY)
    }

    /** 締めと支払いの書き方を spec（`close=20;after=1;pay=10`）にする。 */
    @JvmStatic
    fun parse(text: String): String = try {
        parseImpl(text)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PARSE, arrayOf<Any?>(text))
    }

    private fun parseImpl(text: String): String = readTerms(text).spec()

    /** 書き方か spec を日本語の書き方（`20日締め翌月10日払い`）にする。 */
    @JvmStatic
    fun format(text: String): String = try {
        formatImpl(text)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FORMAT, arrayOf<Any?>(text))
    }

    private fun formatImpl(text: String): String = readTerms(text).japanese()

    /** date を含む締めの期間の締め日。 */
    @JvmStatic
    fun closingDate(date: LocalDate, closingDay: Long): LocalDate {
        try {
            return closingDateImpl(date, closingDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATE, arrayOf<Any?>(date, closingDay))
        }
    }

    private fun closingDateImpl(date: LocalDate, closingDay: Long): LocalDate {
        needClose(closingDay)
        return DateCore.dateOf(TermsUtil.closingOrd(DateCore.ordOf(date), closingDay.toInt()).toLong())
    }

    /** date を含む締めの期間 [初日, 締め日]。 */
    @JvmStatic
    fun closingPeriod(date: LocalDate, closingDay: Long): List<LocalDate> {
        try {
            return closingPeriodImpl(date, closingDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_PERIOD, arrayOf<Any?>(date, closingDay))
        }
    }

    private fun closingPeriodImpl(date: LocalDate, closingDay: Long): List<LocalDate> {
        needClose(closingDay)
        val e = TermsUtil.closingOrd(DateCore.ordOf(date), closingDay.toInt())
        val v = DateCore.fromOrd(e)
        return listOf(
            DateCore.dateOf(prevCloseNextDay(v[0], v[1], closingDay.toInt()).toLong()),
            DateCore.dateOf(e.toLong()),
        )
    }

    /** 年月 fromYm〜toYm（`YYYY-MM`）の月ごとの締め日の一覧。1,200 か月まで。 */
    @JvmStatic
    fun closingDates(fromYm: String, toYm: String, closingDay: Int): List<LocalDate> {
        try {
            return closingDatesImpl(fromYm, toYm, closingDay)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATES, arrayOf<Any?>(fromYm, toYm, closingDay))
        }
    }

    private fun closingDatesImpl(fromYm: String, toYm: String, closingDay: Int): List<LocalDate> {
        val a = DateCore.parseYm(fromYm)
        val b = DateCore.parseYm(toYm)
        needClose(closingDay.toLong())
        val cnt = (b[0].toLong() * 12 + b[1]) - (a[0].toLong() * 12 + a[1]) + 1
        if (cnt > TermsUtil.MONTH_LIMIT) throw HikariKitError.range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TOO_MANY_MONTHS)
        val out = ArrayList<LocalDate>()
        var k = 0L
        while (k < maxOf(cnt, 0L)) {
            val ym = DateCore.ymAdd(a[0], a[1], k)
            out.add(DateCore.dateOf(TermsUtil.closeOf(ym[0], ym[1], closingDay).toLong()))
            k++
        }
        return out
    }

    /** date の月度（`YYYY-MM`）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。 */
    @JvmStatic
    fun fiscalMonth(date: LocalDate, closingDay: Int, naming: Int): String {
        try {
            return fiscalMonthImpl(date, closingDay, naming)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH, arrayOf<Any?>(date, closingDay, naming))
        }
    }

    private fun fiscalMonthImpl(date: LocalDate, closingDay: Int, naming: Int): String {
        TermsUtil.needEnum(naming.toLong(), 0, 1)
        needClose(closingDay.toLong())
        needNaming(closingDay, naming)
        val v = DateCore.fromOrd(TermsUtil.closingOrd(DateCore.ordOf(date), closingDay))
        var y = v[0]
        var m = v[1]
        if (naming == 1 && closingDay != 0) {
            val ym = DateCore.ymAdd(y, m, -1)
            y = ym[0]
            m = ym[1]
        }
        return DateCore.fmtYm(y, m)
    }

    /** 月度 ym（`YYYY-MM`）の期間 [初日, 末日]。 */
    @JvmStatic
    fun fiscalMonthRange(ym: String, closingDay: Int, naming: Int): List<LocalDate> {
        try {
            return fiscalMonthRangeImpl(ym, closingDay, naming)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH_RANGE, arrayOf<Any?>(ym, closingDay, naming))
        }
    }

    private fun fiscalMonthRangeImpl(ym: String, closingDay: Int, naming: Int): List<LocalDate> {
        TermsUtil.needEnum(naming.toLong(), 0, 1)
        val v = DateCore.parseYm(ym)
        val y = v[0]
        val m = v[1]
        needClose(closingDay.toLong())
        needNaming(closingDay, naming)
        if (naming == 1 && closingDay != 0) {
            val n = DateCore.ymAdd(y, m, 1)
            return listOf(
                DateCore.dateOf(TermsUtil.closeOf(y, m, closingDay).toLong() + 1),
                DateCore.dateOf(TermsUtil.closeOf(n[0], n[1], closingDay).toLong()),
            )
        }
        return listOf(
            DateCore.dateOf(prevCloseNextDay(y, m, closingDay).toLong()),
            DateCore.dateOf(TermsUtil.closeOf(y, m, closingDay).toLong()),
        )
    }

    /** 取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。 */
    @JvmStatic
    fun paymentDate(date: LocalDate, terms: String, calendar: String, adjust: Int): LocalDate {
        try {
            return paymentDateImpl(date, terms, calendar, adjust)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATE, arrayOf<Any?>(date, terms, calendar, adjust))
        }
    }

    private fun paymentDateImpl(date: LocalDate, terms: String, calendar: String, adjust: Int): LocalDate {
        TermsUtil.needEnum(adjust.toLong(), 0, 4)
        val t = readTerms(terms)
        val cal = TermsUtil.parseCalendar(calendar)
        return DateCore.dateOf(TermsUtil.adjustDay(cal, payOrd(DateCore.ordOf(date), t), adjust).toLong())
    }

    /** 年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。 */
    @JvmStatic
    fun paymentDates(fromYm: String, toYm: String, terms: String, calendar: String, adjust: Int): List<LocalDate> {
        try {
            return paymentDatesImpl(fromYm, toYm, terms, calendar, adjust)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATES, arrayOf<Any?>(fromYm, toYm, terms, calendar, adjust))
        }
    }

    private fun paymentDatesImpl(fromYm: String, toYm: String, terms: String, calendar: String, adjust: Int): List<LocalDate> {
        TermsUtil.needEnum(adjust.toLong(), 0, 4)
        val a = DateCore.parseYm(fromYm)
        val b = DateCore.parseYm(toYm)
        val t = readTerms(terms)
        val cal = TermsUtil.parseCalendar(calendar)
        val cnt = (b[0].toLong() * 12 + b[1]) - (a[0].toLong() * 12 + a[1]) + 1
        if (cnt > TermsUtil.MONTH_LIMIT) throw HikariKitError.range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TOO_MANY_MONTHS)
        val out = ArrayList<LocalDate>()
        var k = 0L
        while (k < maxOf(cnt, 0L)) {
            val ym = DateCore.ymAdd(a[0], a[1], k)
            out.add(DateCore.dateOf(TermsUtil.adjustDay(cal, payOrd(TermsUtil.closeOf(ym[0], ym[1], t.close), t), adjust).toLong()))
            k++
        }
        return out
    }

    /** 手形のサイト（`90日`・`3か月`・`90d`・`3m`）の満期日。休みの日は adjust で寄せる。 */
    @JvmStatic
    fun billDueDate(date: LocalDate, site: String, calendar: String, adjust: Int): LocalDate {
        try {
            return billDueDateImpl(date, site, calendar, adjust)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_BILL_DUE_DATE, arrayOf<Any?>(date, site, calendar, adjust))
        }
    }

    private fun billDueDateImpl(date: LocalDate, site: String, calendar: String, adjust: Int): LocalDate {
        TermsUtil.needEnum(adjust.toLong(), 0, 4)
        val s = TermsUtil.squash(site)
        if (s.isEmpty()) throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        val vj = TermsUtil.digitsAt(s, 0, 6)
        val v = vj.first
        val rest = s.substring(vj.second)
        val days: Boolean = if (DAY_UNITS.contains(rest)) {
            true
        } else if (MONTH_UNITS.contains(rest)) {
            false
        } else {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE)
        }
        if (v < 1) throw HikariKitError.invalidMsg("サイトは 1 以上です", DatesTermsErrorCodes.BAD_TERM_LENGTH)
        val cal = TermsUtil.parseCalendar(calendar)
        val base = DateCore.ordOf(date)
        val d: Int
        if (days) {
            if (v > TermsUtil.SITE_DAYS_MAX) throw HikariKitError.range("日数は 3650 までです", DatesTermsErrorCodes.TERM_TOO_LONG)
            d = DateCore.chk(base + v)
        } else {
            if (v > TermsUtil.SITE_MONTHS_MAX) throw HikariKitError.range("月数は 120 までです", DatesTermsErrorCodes.TERM_TOO_LONG)
            d = TermsUtil.addMonthsOrd(base, v, 0)
        }
        return DateCore.dateOf(TermsUtil.adjustDay(cal, d, adjust).toLong())
    }
}
