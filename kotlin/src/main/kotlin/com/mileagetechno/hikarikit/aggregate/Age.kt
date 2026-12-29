package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.aggregate.AggUtil.pdate
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.needList
import com.mileagetechno.hikarikit.datescalc.DateCore

/** 年齢階級（aggregate.age.*）。 */
object Age {
    private const val AGE_MAX = 200

    /** 満年齢（誕生日の前日までは 1 を引く）。 */
    private fun age(birth: Int, on: Int): Int {
        val b = DateCore.fromOrd(birth)
        val o = DateCore.fromOrd(on)
        var a = o[0] - b[0]
        if (o[1] * 100 + o[2] < b[1] * 100 + b[2]) a--
        return a
    }

    private fun needBand(width: Int, openFrom: Int) {
        if (width < 1 || width > 100) throw HikariKitError.invalidMsg("幅は 1〜100 です", AggregateErrorCodes.BAD_BAND_WIDTH)
        if (openFrom < 0 || openFrom > AGE_MAX) throw HikariKitError.invalidMsg("まとめる年齢は 0〜200 です", AggregateErrorCodes.BAD_OPEN_FROM)
        if (openFrom > 0 && openFrom % width != 0) throw HikariKitError.invalidMsg("まとめる年齢は幅の倍数です", AggregateErrorCodes.BAD_OPEN_FROM)
    }

    /** 年齢の階級名（幅 width ごと「35-39」、openFrom 以上は「65+」。openFrom 0 はまとめない）。 */
    @JvmStatic
    fun ageBand(age: Int, width: Int, openFrom: Int): String {
        try {
            return ageBandImpl(age, width, openFrom)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_AGE_AGE_BAND, arrayOf<Any?>(age, width, openFrom))
        }
    }

    private fun ageBandImpl(age: Int, width: Int, openFrom: Int): String {
        if (age < 0) throw HikariKitError.invalidMsg("年齢が負です", AggregateErrorCodes.AGE_NEGATIVE)
        if (age > AGE_MAX) throw HikariKitError.range("年齢は 200 までです", AggregateErrorCodes.AGE_TOO_LARGE)
        needBand(width, openFrom)
        if (openFrom > 0 && age >= openFrom) return "$openFrom+"
        val lo = age / width * width
        return "$lo-${lo + width - 1}"
    }

    /** 生年月日の一覧を基準日 asof の年齢で階級に分けて [階級, 人数] を返す（空の階級も補う）。 */
    @JvmStatic
    fun byAgeBand(births: List<String>, asof: String, width: Int, openFrom: Int): List<List<String>> {
        try {
            return byAgeBandImpl(births, asof, width, openFrom)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_AGE_BY_AGE_BAND, arrayOf<Any?>(births, asof, width, openFrom))
        }
    }

    private fun byAgeBandImpl(births: List<String>, asof: String, width: Int, openFrom: Int): List<List<String>> {
        val bs = needList(births)
        val on = pdate(asof)
        needBand(width, openFrom)
        val ds = ArrayList<Int>()
        for (b in bs) ds.add(pdate(b))
        for (d in ds) {
            if (d > on) throw HikariKitError.invalidMsg("基準日より後の生年月日があります", AggregateErrorCodes.BIRTH_AFTER_BASE_DATE)
        }
        val out = ArrayList<List<String>>()
        if (ds.isEmpty()) return out
        val ages = ArrayList<Int>()
        var mx = 0
        for (d in ds) {
            val a = age(d, on)
            ages.add(a)
            mx = if (ages.size == 1) a else maxOf(mx, a)
        }
        if (mx > AGE_MAX) throw HikariKitError.range("年齢は 200 までです", AggregateErrorCodes.AGE_TOO_LARGE)
        val cnt = HashMap<Int, Int>()
        var lo = 0
        var hi = 0
        var first = true
        for (a in ages) {
            val k = if (openFrom > 0 && a >= openFrom) openFrom else a / width * width
            val c = cnt[k]
            cnt[k] = if (c == null) 1 else c + 1
            lo = if (first) k else minOf(lo, k)
            hi = if (first) k else maxOf(hi, k)
            first = false
        }
        var k = lo
        while (k <= hi) {
            val lab = if (openFrom > 0 && k >= openFrom) "$openFrom+" else "$k-${k + width - 1}"
            val c = cnt[k]
            out.add(arrayListOf(lab, (c ?: 0).toString()))
            k += width
        }
        return out
    }
}
