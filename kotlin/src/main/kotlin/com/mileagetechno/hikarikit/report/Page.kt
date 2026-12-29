package com.mileagetechno.hikarikit.report

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/** 改ページ（report.page.*）。行の種類の並び（D 明細・S1〜S8 小計・G 合計）から、ページの切れ目・ページ番号・繰越を出す。 */
object Page {
    private val PAGE_KNOWN: List<String> = listOf("head", "keep", "newpage")

    private fun kinds(ks: List<String>): List<String> {
        for (k in ks) {
            val ok = k == "D" || k == "G" || (k.length == 2 && k[0] == 'S' && k[1] >= '1' && k[1] <= '8')
            if (!ok) {
                throw HikariKitError.invalidMsg("行の種類が不正です", ReportErrorCodes.BAD_ROW_KIND)
            }
        }
        return ks
    }

    /** 各ページの先頭の行（0 始まりの行番号）。 */
    private fun pageStarts(kinds: List<String>, perPage: Int, sp: Map<String, String>): List<Int> {
        val head = Spec.specInt(sp, "head", 0L, Util.PER_PAGE_MAX.toLong(), 0L).toInt()
        val keep = Spec.specInt(sp, "keep", 0L, 1L, 1L)
        val newpage = Spec.specInt(sp, "newpage", 0L, Util.KEY_MAX.toLong(), 0L).toInt()
        val cap = perPage - head
        if (cap < 1) {
            throw HikariKitError.invalid("head", "見出しの行数が 1 ページの行数以上です", ReportErrorCodes.HEAD_TOO_LARGE)
        }
        val n = kinds.size
        val starts = ArrayList<Int>()
        if (n == 0) {
            return starts
        }
        var pageStart = 0
        starts.add(0)
        var forced = false
        for (i in 0 until n) {
            if (i > pageStart) {
                val cnt = i - pageStart
                var newp = false
                var j = i
                if (forced) {
                    newp = true
                } else if (cnt >= cap) {
                    newp = true
                    if (keep == 1L && kinds[i] != "D") {
                        var t = i
                        while (t > pageStart + 1 && kinds[t] != "D") {
                            t--
                        }
                        if (kinds[t] == "D") {
                            j = t
                        }
                    }
                }
                if (newp) {
                    starts.add(j)
                    pageStart = j
                }
            }
            val k = kinds[i]
            forced = newpage > 0 && k[0] == 'S' && (k[1] - '0') <= newpage
        }
        return starts
    }

    private fun perPage(v: Int): Int {
        if (v < 1) {
            throw HikariKitError.invalidMsg("1 ページの行数は 1 以上です", ReportErrorCodes.PER_PAGE_TOO_SMALL)
        }
        if (v > Util.PER_PAGE_MAX) {
            throw HikariKitError.range("1 ページの行数は 1000 までです", ReportErrorCodes.PER_PAGE_TOO_LARGE)
        }
        return v
    }

    /** 各ページの先頭の行番号（1 始まり）。spec: head（見出しの行数）・keep（小計・合計を明細から離さない）・newpage（この段以上の小計の後で改ページ）。 */
    @JvmStatic
    fun breaks(kinds: List<String>, perPage: Int, spec: String): List<Int> {
        try {
            return breaksImpl(kinds, perPage, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_BREAKS, arrayOf<Any?>(kinds, perPage, spec))
        }
    }

    private fun breaksImpl(kinds: List<String>, perPage: Int, spec: String): List<Int> {
        val ks = kinds(Scaled.needList(kinds))
        val pp = perPage(perPage)
        val sp = Spec.parse(spec, PAGE_KNOWN, Util.NONE)
        val out = ArrayList<Int>()
        for (s in pageStarts(ks, pp, sp)) {
            out.add(s + 1)
        }
        return out
    }

    /** 各行のページ番号（1 始まり）。 */
    @JvmStatic
    fun numbers(kinds: List<String>, perPage: Int, spec: String): List<Int> {
        try {
            return numbersImpl(kinds, perPage, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_NUMBERS, arrayOf<Any?>(kinds, perPage, spec))
        }
    }

    private fun numbersImpl(kinds: List<String>, perPage: Int, spec: String): List<Int> {
        val ks = kinds(Scaled.needList(kinds))
        val pp = perPage(perPage)
        val sp = Spec.parse(spec, PAGE_KNOWN, Util.NONE)
        val starts = pageStarts(ks, pp, sp)
        val out = ArrayList<Int>()
        var pg = 0
        var nxt = 0
        for (i in ks.indices) {
            while (nxt < starts.size && starts[nxt] <= i) {
                pg++
                nxt++
            }
            out.add(pg)
        }
        return out
    }

    /** ページごとの繰越 `[ページ, 前から繰越, このページの計, 次へ繰越]`。金額の空欄は 0。 */
    @JvmStatic
    fun carry(amounts: List<String>, pages: List<Int>): List<List<String>> {
        try {
            return carryImpl(amounts, pages)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_CARRY, arrayOf<Any?>(amounts, pages))
        }
    }

    private fun carryImpl(amounts: List<String>, pages: List<Int>): List<List<String>> {
        val items = Scaled.needList(amounts)
        val ps = Scaled.needList(pages)
        if (items.size != ps.size) {
            throw HikariKitError.invalidMsg("件数が違います", ReportErrorCodes.COUNT_MISMATCH)
        }
        val out = ArrayList<List<String>>()
        if (ps.isEmpty()) {
            return out
        }
        var bad = ps[0] != 1
        var i0 = 1
        while (i0 < ps.size && !bad) {
            val d = ps[i0].toLong() - ps[i0 - 1].toLong()
            if (d != 0L && d != 1L) {
                bad = true
            }
            i0++
        }
        if (bad) {
            throw HikariKitError.invalidMsg("ページ番号は 1 から 0 か 1 ずつ増えます", ReportErrorCodes.BAD_PAGE_NUMBERS)
        }
        val parsed = ArrayList<Scaled.Dec?>()
        var s = 0
        for (a in items) {
            val d: Scaled.Dec? = if (a.isEmpty()) null else Scaled.parseDec(a)
            parsed.add(d)
            if (d != null) {
                s = maxOf(s, d.sc)
            }
        }
        val xs = ArrayList<BigInteger>()
        for (d in parsed) {
            xs.add(if (d != null) Scaled.rescale(d.m, d.sc, s) else BigInteger.ZERO)
        }
        val npage = ps[ps.size - 1]
        val tot = Array(npage + 1) { BigInteger.ZERO }
        for (i in ps.indices) {
            tot[ps[i]] = tot[ps[i]].add(xs[i])
        }
        var cin = BigInteger.ZERO
        for (p in 1..npage) {
            val cout = cin.add(tot[p])
            val r = ArrayList<String>()
            r.add(p.toString())
            r.add(Scaled.fmtAns(cin, s))
            r.add(Scaled.fmtAns(tot[p], s))
            r.add(Scaled.fmtAns(cout, s))
            out.add(r)
            cin = cout
        }
        return out
    }
}
