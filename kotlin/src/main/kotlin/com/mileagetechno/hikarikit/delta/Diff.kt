package com.mileagetechno.hikarikit.delta

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS
import com.mileagetechno.hikarikit.migrate.MigrateCore.cell
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import java.util.TreeMap

/** 前後の表の差分（追加・変更・削除）の抽出（関数 id `delta.diff.*`）。 */
object Diff {
    private class DSpec(
        val key: List<Int>,
        val cols: List<Int>?,
        val header: Boolean,
        val dupkey: Int,
        val trim: Boolean,
        val num: List<Int>,
    )

    private fun deltaSpec(spec: String): DSpec {
        val o = MigrateCore.parseOptsReq(spec, arrayOf("key", "cols", "header", "dupkey", "trim", "num"), "key")
        val key = MigrateCore.parseCols(o["key"]!!, "key", 20)
        val cols = MigrateCore.optCols(o, "cols", MAX_COLS)
        if (cols != null) {
            for (c in cols) {
                if (key.contains(c)) throw HikariKitError.invalid("cols", "不正な値です", DeltaErrorCodes.COLS_OVERLAP_KEY)
            }
        }
        val n = MigrateCore.optCols(o, "num", MAX_COLS)
        val num: List<Int> = n ?: ArrayList()
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val dupkey = MigrateCore.optInt(o, "dupkey", 0, 2, 0)
        val trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        return DSpec(key, cols, header, dupkey, trim, num)
    }

    private class Item(val key: List<String>, val idx: Int, var row: List<String>)

    /** キーの順に並べた行。同じキーは dupkey: 0 INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定。 */
    private fun loadKeyed(table: List<List<String>>, sp: DSpec, label: String): List<Item> {
        MigrateCore.checkTable(table)
        val items = ArrayList<Item>()
        for (i in 1..table.size) {
            if (sp.header && i == 1) continue
            val r = table[i - 1]
            val k = ArrayList<String>()
            for (c in sp.key) {
                val v = cell(r, c)
                k.add(if (sp.trim) strip(v) else v)
            }
            items.add(Item(k, i, r))
        }
        items.sortWith(Comparator { a, b -> MigrateCore.cmpList(a.key, b.key) }) // 安定な並べ替え（同じキーは行の順）
        val out = ArrayList<Item>()
        var minDup = -1
        for (it in items) {
            if (out.isNotEmpty() && out[out.size - 1].key == it.key) {
                if (minDup < 0 || it.idx < minDup) minDup = it.idx
                if (sp.dupkey == 2) out[out.size - 1].row = it.row
                continue
            }
            out.add(Item(it.key, it.idx, it.row))
        }
        if (minDup >= 0 && sp.dupkey == 0) {
            throw HikariKitError.invalid("$label:$minDup", "不正な値です", DeltaErrorCodes.DUPLICATE_KEY) // 2 回目以降の行のうち、いちばん若い行
        }
        return out
    }

    private fun cellsEqual(a0: String, b0: String, trim: Boolean, numeric: Boolean): Boolean {
        var a = a0
        var b = b0
        if (trim) {
            a = strip(a)
            b = strip(b)
        }
        if (numeric) {
            if (a.isEmpty() && b.isEmpty()) return true
            try {
                return MigrateCore.decCmp(MigrateCore.readNumber(a, 0), MigrateCore.readNumber(b, 0)) == 0
            } catch (e: IllegalArgumentException) {
                return a == b
            }
        }
        return a == b
    }

    private class Event(val kind: Char, val ra: List<String>?, val rb: List<String>?, val ch: List<Int>)

    private class Result(val key: List<Int>, val events: List<Event>)

    private fun delta(before: List<List<String>>, after: List<List<String>>, spec: String): Result {
        val sp = deltaSpec(spec)
        val a = loadKeyed(before, sp, "before")
        val b = loadKeyed(after, sp, "after")
        val w = maxOf(MigrateCore.width(before), MigrateCore.width(after))
        var cmpCols = sp.cols
        if (cmpCols == null) {
            val l = ArrayList<Int>()
            for (c in 1..w) {
                if (!sp.key.contains(c)) l.add(c)
            }
            cmpCols = l
        }
        val events = ArrayList<Event>()
        var i = 0
        var j = 0
        while (i < a.size || j < b.size) {
            val c = if (j >= b.size) -1 else if (i >= a.size) 1 else MigrateCore.cmpList(a[i].key, b[j].key)
            if (c < 0) {
                events.add(Event('D', a[i].row, null, ArrayList()))
                i++
            } else if (c > 0) {
                events.add(Event('A', null, b[j].row, ArrayList()))
                j++
            } else {
                val ra = a[i].row
                val rb = b[j].row
                val ch = ArrayList<Int>()
                for (cc in cmpCols) {
                    if (!cellsEqual(cell(ra, cc), cell(rb, cc), sp.trim, sp.num.contains(cc))) ch.add(cc)
                }
                events.add(Event(if (ch.isEmpty()) 'U' else 'C', ra, rb, ch))
                i++
                j++
            }
        }
        return Result(sp.key, events)
    }

    private fun row(vararg cells: String): MutableList<String> = ArrayList(cells.toList())

    /** 前後の表の差分（種別|列|前|後|キー…。追加 A・削除 D・変更 C は変わった列ごと）。 */
    @JvmStatic
    fun diff(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> {
        try {
            return diffImpl(before, after, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_DIFF, arrayOf<Any?>(before, after, spec))
        }
    }

    private fun diffImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> {
        val r = delta(before, after, spec)
        val out = ArrayList<List<String>>()
        for (e in r.events) {
            val keycells = ArrayList<String>()
            val src = e.rb ?: e.ra!!
            for (c in r.key) keycells.add(cell(src, c))
            if (e.kind == 'A' || e.kind == 'D') {
                val x = row(e.kind.toString(), "0", "", "")
                x.addAll(keycells)
                out.add(x)
            } else if (e.kind == 'C') {
                for (c in e.ch) {
                    val x = row("C", c.toString(), cell(e.ra!!, c), cell(e.rb!!, c))
                    x.addAll(keycells)
                    out.add(x)
                }
            }
        }
        return out
    }

    private fun rowsOf(r: Result, kind: Char, after: Boolean): List<List<String>> {
        val out = ArrayList<List<String>>()
        for (e in r.events) {
            if (e.kind == kind) out.add(ArrayList(if (after) e.rb!! else e.ra!!))
        }
        return out
    }

    /** 追加された行。 */
    @JvmStatic
    fun added(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> = try {
        addedImpl(before, after, spec)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_ADDED, arrayOf<Any?>(before, after, spec))
    }

    private fun addedImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> =
        rowsOf(delta(before, after, spec), 'A', true)

    /** 削除された行。 */
    @JvmStatic
    fun deleted(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> = try {
        deletedImpl(before, after, spec)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_DELETED, arrayOf<Any?>(before, after, spec))
    }

    private fun deletedImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> =
        rowsOf(delta(before, after, spec), 'D', false)

    /** 変更された行（後の姿）。 */
    @JvmStatic
    fun changedRows(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> = try {
        changedRowsImpl(before, after, spec)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_CHANGED_ROWS, arrayOf<Any?>(before, after, spec))
    }

    private fun changedRowsImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> =
        rowsOf(delta(before, after, spec), 'C', true)

    /** 追加・変更・削除・変更なしの件数。 */
    @JvmStatic
    fun summary(before: List<List<String>>, after: List<List<String>>, spec: String): List<Int> {
        try {
            return summaryImpl(before, after, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_SUMMARY, arrayOf<Any?>(before, after, spec))
        }
    }

    private fun summaryImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<Int> {
        val n = IntArray(4)
        for (e in delta(before, after, spec).events) {
            n[if (e.kind == 'A') 0 else if (e.kind == 'C') 1 else if (e.kind == 'D') 2 else 3]++
        }
        return n.toList()
    }

    /** 列ごとの変更の件数（列|件数）。 */
    @JvmStatic
    fun changedColumns(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> {
        try {
            return changedColumnsImpl(before, after, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_CHANGED_COLUMNS, arrayOf<Any?>(before, after, spec))
        }
    }

    private fun changedColumnsImpl(before: List<List<String>>, after: List<List<String>>, spec: String): List<List<String>> {
        val cnt = TreeMap<Int, Int>()
        for (e in delta(before, after, spec).events) {
            for (c in e.ch) cnt[c] = (cnt[c] ?: 0) + 1
        }
        val out = ArrayList<List<String>>()
        for ((k, v) in cnt) out.add(row(k.toString(), v.toString()))
        return out
    }

    /** 前後で差分が無いか。 */
    @JvmStatic
    fun isSame(before: List<List<String>>, after: List<List<String>>, spec: String): Boolean {
        try {
            return isSameImpl(before, after, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_IS_SAME, arrayOf<Any?>(before, after, spec))
        }
    }

    private fun isSameImpl(before: List<List<String>>, after: List<List<String>>, spec: String): Boolean {
        for (e in delta(before, after, spec).events) {
            if (e.kind != 'U') return false
        }
        return true
    }
}
