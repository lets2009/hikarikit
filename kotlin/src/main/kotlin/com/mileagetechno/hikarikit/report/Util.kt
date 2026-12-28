package com.mileagetechno.hikarikit.report

import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** 帳票の組み立ての内部の部品（列番号の読み取り・表の形・切れ目の段）。 */
internal object Util {
    @JvmField
    val NONE: List<String> = ArrayList()
    const val KEY_MAX = 8
    const val PER_PAGE_MAX = 1000

    fun digits(s: String): Boolean {
        if (s.isEmpty()) {
            return false
        }
        for (i in 0 until s.length) {
            val c = s[i]
            if (c < '0' || c > '9') {
                return false
            }
        }
        return true
    }

    /** Python の `str.split(",")` と同じ（末尾の空も残す）。 */
    fun split(s: String, sep: Char): List<String> {
        val out = ArrayList<String>()
        var st = 0
        while (true) {
            val i = s.indexOf(sep, st)
            if (i < 0) {
                out.add(s.substring(st))
                return out
            }
            out.add(s.substring(st, i))
            st = i + 1
        }
    }

    /** `1,2,3`（1 始まりの列番号）→ リスト。重複・0・形の誤りは INVALID@what。 */
    fun cols(s: String, what: String): List<Int> {
        val out = ArrayList<Int>()
        if (s.isEmpty()) {
            return out
        }
        for (p in split(s, ',')) {
            if (!digits(p) || p.length > 4 || p.toInt() < 1) {
                throw HikariKitError.invalid(what, "列番号が不正です", ReportErrorCodes.BAD_COLUMN_LIST)
            }
            val v = p.toInt()
            if (out.contains(v)) {
                throw HikariKitError.invalid(what, "列番号が重複しています", ReportErrorCodes.BAD_COLUMN_LIST)
            }
            out.add(v)
        }
        return out
    }

    /** 全部の行の列数が同じであること（列数を返す）。 */
    fun rect(rows: List<List<String>>): Int {
        if (rows.isEmpty()) {
            return 0
        }
        val w = rows[0].size
        for (r in rows) {
            if (r.size != w) {
                throw HikariKitError.invalidMsg("行の列数がそろっていません", ReportErrorCodes.RAGGED_ROWS)
            }
        }
        if (w < 1) {
            throw HikariKitError.invalidMsg("列がありません", ReportErrorCodes.NO_COLUMNS)
        }
        return w
    }

    /** 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。 */
    fun levels(rows: List<List<String>>, keys: List<Int>): IntArray {
        val out = IntArray(rows.size)
        for (i in 1 until rows.size) {
            val r = rows[i]
            val p = rows[i - 1]
            for (j in keys.indices) {
                val k = keys[j] - 1
                if (r[k] != p[k]) {
                    out[i] = j + 1
                    break
                }
            }
        }
        return out
    }
}
