package com.mileagetechno.hikarikit.datesterms

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.datescalc.DateCore
import java.time.LocalDate

/** 日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。 */
object Prorate {
    /** 日割りの金額の上限 */
    private const val AMOUNT_MAX = 1000000000000L

    /** 引数の検査 → (年, 月, 開始の日, 終了の日) */
    private fun prorateArgs(amount: Long, a: Int, b: Int): IntArray {
        if (amount < 0) throw HikariKitError.invalidMsg("金額が負です")
        if (amount > AMOUNT_MAX) throw HikariKitError.range("金額は 10^12 までです")
        if (a > b) throw HikariKitError.invalidMsg("開始が終了より後です")
        val fa = DateCore.fromOrd(a)
        val fb = DateCore.fromOrd(b)
        if (fa[0] != fb[0] || fa[1] != fb[1]) throw HikariKitError.invalidMsg("開始と終了は同じ月です")
        return intArrayOf(fa[0], fa[1], fa[2], fb[2])
    }

    /**
     * 月額 amount を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
     * 月の初日から末日までなら amount そのまま。
     */
    @JvmStatic
    fun prorate(amount: Long, fromDate: LocalDate, toDate: LocalDate, basis: Int, mode: Int): Long {
        TermsUtil.needEnum(basis.toLong(), 0, 1)
        TermsUtil.needEnum(mode.toLong(), 0, 3)
        val a = DateCore.ordOf(fromDate)
        val b = DateCore.ordOf(toDate)
        val v = prorateArgs(amount, a, b)
        val dm = DateCore.dim(v[0], v[1])
        if (v[2] == 1 && v[3] == dm) return amount
        val days = b.toLong() - a + 1
        if (basis == 0) return Num.roundDiv(amount * days, dm.toLong(), mode)
        return Num.roundDiv(amount * minOf(days, 30L), 30L, mode)
    }

    /** 月額 amount を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数）。 */
    @JvmStatic
    fun prorateBusiness(amount: Long, fromDate: LocalDate, toDate: LocalDate, calendar: String, mode: Int): Long {
        TermsUtil.needEnum(mode.toLong(), 0, 3)
        val a = DateCore.ordOf(fromDate)
        val b = DateCore.ordOf(toDate)
        val v = prorateArgs(amount, a, b)
        val cal = TermsUtil.parseCalendar(calendar)
        val first = DateCore.toOrd(v[0], v[1], 1)
        val last = DateCore.toOrd(v[0], v[1], DateCore.dim(v[0], v[1]))
        var den = 0L
        for (n in first..last) if (TermsUtil.isBd(cal, n)) den++
        if (den == 0L) throw HikariKitError.invalidMsg("その月に営業日がありません")
        var num = 0L
        for (n in a..b) if (TermsUtil.isBd(cal, n)) num++
        return Num.roundDiv(amount * num, den, mode)
    }
}
