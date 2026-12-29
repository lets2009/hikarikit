package com.mileagetechno.hikarikit.report

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/**
 * キーが変わる所（report.break.*）。小計・合計の行を差し込む、切れ目の段を調べる、キーごとの累計を出す。
 * 合計する列は小数（桁数は列ごとに最大のものにそろえる）。積み上げは 64 ビットを超えてよく、出力する小計・合計だけを答えとして確かめる。
 */
object Break {
    private val BREAK_KNOWN: List<String>
    private val RUN_KNOWN: List<String> = listOf("keys", "sum")

    init {
        val k = ArrayList<String>(listOf("keys", "sum", "grand", "labelcol", "single", "detail", "g"))
        for (i in 1..Util.KEY_MAX) {
            k.add("s$i")
        }
        BREAK_KNOWN = k
    }

    /** 積み上げの作業状態。 */
    private class State(val nKeys: Int, val nSums: Int) {
        val acc: Array<Array<BigInteger>> = Array(nKeys + 1) { zeros(nSums) }
        val cnt: IntArray = IntArray(nKeys + 1)
    }

    private fun zeros(n: Int): Array<BigInteger> = Array(n) { BigInteger.ZERO }

    /**
     * 小計・合計の行を差し込む。結果の各行は「種類（D 明細・S1〜S8 小計・G 合計）」を先頭に足した行。
     * spec: keys（切れ目の列）・sum（合計する列）・grand・single・detail（0 か 1。既定 1）・labelcol・s1〜s8・g（見出し）。
     */
    @JvmStatic
    fun insertTotals(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return insertTotalsImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_INSERT_TOTALS, arrayOf<Any?>(table, spec))
        }
    }

    private fun insertTotalsImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val rows = Scaled.needRows(table)
        val sp = Spec.parse(spec, BREAK_KNOWN, Util.NONE)
        val keys = Util.cols(if (sp.containsKey("keys")) sp["keys"]!! else "", "keys")
        val sums = Util.cols(if (sp.containsKey("sum")) sp["sum"]!! else "", "sum")
        val grand = Spec.specInt(sp, "grand", 0L, 1L, 1L)
        val single = Spec.specInt(sp, "single", 0L, 1L, 1L)
        val detail = Spec.specInt(sp, "detail", 0L, 1L, 1L)
        var labelcol: Int? = null
        if (sp.containsKey("labelcol")) {
            val lcs = Util.cols(sp["labelcol"]!!, "labelcol")
            if (lcs.size != 1) {
                throw HikariKitError.invalid("labelcol", "labelcol は列 1 つです", ReportErrorCodes.BAD_LABEL_COLUMN)
            }
            labelcol = lcs[0]
        }
        if (keys.size > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS)
        }
        val ks = HashSet<Int>(keys)
        for (s in sums) {
            if (ks.contains(s)) {
                throw HikariKitError.invalid("sum", "キーの列は合計できません", ReportErrorCodes.SUM_KEY_OVERLAP)
            }
        }
        if (labelcol != null && (keys.contains(labelcol) || sums.contains(labelcol))) {
            throw HikariKitError.invalid("labelcol", "見出しの列がキー・合計の列と重なっています", ReportErrorCodes.BAD_LABEL_COLUMN)
        }
        val nKeys = keys.size
        val labels = arrayOfNulls<String>(nKeys + 1)
        for (j in 1..nKeys) {
            labels[j] = if (sp.containsKey("s$j")) sp["s$j"]!! else "小計"
        }
        val glabel = if (sp.containsKey("g")) sp["g"]!! else "合計"
        for (name in sp.keys) {
            if (name.startsWith("s") && Util.digits(name.substring(1)) && name.substring(1).toInt() > nKeys) {
                throw HikariKitError.invalid(name, "キーの数より大きい段の見出しです", ReportErrorCodes.BAD_LEVEL_LABEL)
            }
        }
        val w = Util.rect(rows)
        val all = ArrayList<Int>(keys)
        all.addAll(sums)
        if (labelcol != null) {
            all.add(labelcol)
        }
        for (c in all) {
            if (c > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE)
            }
        }
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) {
            return out
        }
        val nSums = sums.size
        val sc = IntArray(nSums)
        val xs = ArrayList<Array<BigInteger>>()
        for (si in 0 until nSums) {
            val c = sums[si]
            val ps = ArrayList<Scaled.Dec>()
            for (r in rows) {
                ps.add(Scaled.parseDec(r[c - 1]))
            }
            var s = 0
            for (d in ps) {
                s = maxOf(s, d.sc)
            }
            sc[si] = s
            xs.add(Array(rows.size) { i -> Scaled.rescale(ps[i].m, ps[i].sc, s) })
        }
        val lv = Util.levels(rows, keys)
        val n = rows.size
        val st = State(nKeys, nSums)
        for (i in 0 until n) {
            if (i > 0 && lv[i] > 0) {
                close(st, lv[i], i - 1, single, out, rows, keys, sums, sc, labelcol, labels, glabel, w)
            }
            if (detail == 1L) {
                val r = ArrayList<String>()
                r.add("D")
                r.addAll(rows[i])
                out.add(r)
            }
            for (lev in 0..nKeys) {
                for (si in 0 until nSums) {
                    st.acc[lev][si] = st.acc[lev][si].add(xs[si][i])
                }
                st.cnt[lev]++
            }
        }
        close(st, 1, n - 1, single, out, rows, keys, sums, sc, labelcol, labels, glabel, w)
        if (grand == 1L) {
            out.add(totalRow(st, 0, n - 1, rows, keys, sums, sc, labelcol, labels, glabel, w))
        }
        return out
    }

    /** level 段目（1〜K）の小計、0 は全体の合計の行。 */
    private fun totalRow(
        st: State, level: Int, iLast: Int, rows: List<List<String>>, keys: List<Int>, sums: List<Int>,
        sc: IntArray, labelcol: Int?, labels: Array<String?>, glabel: String, w: Int
    ): List<String> {
        val row = Array(w) { "" }
        for (j in 0 until level) {
            row[keys[j] - 1] = rows[iLast][keys[j] - 1]
        }
        for (si in sums.indices) {
            row[sums[si] - 1] = Scaled.fmtAns(st.acc[level][si], sc[si])
        }
        if (labelcol != null) {
            row[labelcol - 1] = if (level >= 1) labels[level]!! else glabel
        }
        val out = ArrayList<String>()
        out.add(if (level >= 1) "S$level" else "G")
        out.addAll(row)
        return out
    }

    /** levelFrom 段から K 段までの小計を（深い段から）出して、積み上げを空にする。 */
    private fun close(
        st: State, levelFrom: Int, iLast: Int, single: Long, out: MutableList<List<String>>, rows: List<List<String>>,
        keys: List<Int>, sums: List<Int>, sc: IntArray, labelcol: Int?, labels: Array<String?>, glabel: String, w: Int
    ) {
        for (lev in st.nKeys downTo levelFrom) {
            if (st.cnt[lev] >= 2 || single == 1L) {
                out.add(totalRow(st, lev, iLast, rows, keys, sums, sc, labelcol, labels, glabel, w))
            }
            st.acc[lev] = zeros(st.nSums)
            st.cnt[lev] = 0
        }
    }

    /** 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。keys は列番号のカンマ区切り。 */
    @JvmStatic
    fun breakLevels(table: List<List<String>>, keys: String): List<Int> {
        try {
            return breakLevelsImpl(table, keys)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_BREAK_LEVELS, arrayOf<Any?>(table, keys))
        }
    }

    private fun breakLevelsImpl(table: List<List<String>>, keys: String): List<Int> {
        val rows = Scaled.needRows(table)
        val ks = Util.cols(keys, "keys")
        if (ks.size > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS)
        }
        val w = Util.rect(rows)
        for (k in ks) {
            if (k > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE)
            }
        }
        val out = ArrayList<Int>()
        for (v in Util.levels(rows, ks)) {
            out.add(v)
        }
        return out
    }

    /** キーが変わるたびに 0 に戻る累計。spec: keys・sum（列 1 つ）。 */
    @JvmStatic
    fun runningTotal(table: List<List<String>>, spec: String): List<String> {
        try {
            return runningTotalImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_RUNNING_TOTAL, arrayOf<Any?>(table, spec))
        }
    }

    private fun runningTotalImpl(table: List<List<String>>, spec: String): List<String> {
        val rows = Scaled.needRows(table)
        val sp = Spec.parse(spec, RUN_KNOWN, Util.NONE)
        val keys = Util.cols(if (sp.containsKey("keys")) sp["keys"]!! else "", "keys")
        val sc = Util.cols(if (sp.containsKey("sum")) sp["sum"]!! else "", "sum")
        if (sc.size != 1) {
            throw HikariKitError.invalid("sum", "sum は列 1 つです", ReportErrorCodes.BAD_SUM_COUNT)
        }
        if (keys.size > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS)
        }
        val w = Util.rect(rows)
        val all = ArrayList<Int>(keys)
        all.addAll(sc)
        for (k in all) {
            if (k > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE)
            }
        }
        val ps = ArrayList<Scaled.Dec>()
        for (r in rows) {
            ps.add(Scaled.parseDec(r[sc[0] - 1]))
        }
        val out = ArrayList<String>()
        var s = 0
        for (d in ps) {
            s = maxOf(s, d.sc)
        }
        val lv = Util.levels(rows, keys)
        var t = BigInteger.ZERO
        for (i in ps.indices) {
            val x = Scaled.rescale(ps[i].m, ps[i].sc, s)
            if (lv[i] > 0) {
                t = BigInteger.ZERO
            }
            t = t.add(x)
            out.add(Scaled.fmtAns(t, s))
        }
        return out
    }
}
