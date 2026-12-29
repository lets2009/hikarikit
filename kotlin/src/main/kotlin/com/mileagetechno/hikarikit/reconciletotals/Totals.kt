package com.mileagetechno.hikarikit.reconciletotals

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec
import com.mileagetechno.hikarikit.migrate.MigrateCore.IRow
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN
import com.mileagetechno.hikarikit.migrate.MigrateCore.cell
import com.mileagetechno.hikarikit.migrate.MigrateCore.fmtDec
import com.mileagetechno.hikarikit.migrate.MigrateCore.isDig
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import com.mileagetechno.hikarikit.migrate.MigrateErrorCodes
import java.io.ByteArrayOutputStream
import java.math.BigInteger
import java.security.MessageDigest
import java.util.TreeMap
import java.util.TreeSet

/** 移行の前後の照合: ハッシュ・合計・コントロールトータル・突き合わせ（関数 id `reconcile_totals.total.*`）。 */
object Totals {
    private val UTF8 = Charsets.UTF_8
    private val MASK128: BigInteger = BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE)

    private fun sha256(b: ByteArray): ByteArray = MessageDigest.getInstance("SHA-256").digest(b)

    private fun hex(b: ByteArray, n: Int): String {
        val h = "0123456789abcdef"
        val sb = StringBuilder()
        for (i in 0 until n) {
            sb.append(h[(b[i].toInt() shr 4) and 15]).append(h[b[i].toInt() and 15])
        }
        return sb.toString()
    }

    private fun enc(out: ByteArrayOutputStream, c: String) {
        val b = c.toByteArray(UTF8)
        val n = b.size.toString().toByteArray(UTF8)
        out.write(n, 0, n.size)
        out.write(':'.code)
        out.write(b, 0, b.size)
    }

    /** 列のセル 1 つのダイジェスト（32 バイト）。 */
    private fun cellDigest(c: String): ByteArray {
        val o = ByteArrayOutputStream()
        o.write('C'.code)
        enc(o, c)
        return sha256(o.toByteArray())
    }

    private fun rowDigest(cells: List<String>): ByteArray {
        val o = ByteArrayOutputStream()
        o.write('R'.code)
        val n = cells.size.toString().toByteArray(UTF8)
        o.write(n, 0, n.size)
        o.write(';'.code)
        for (c in cells) enc(o, c)
        return sha256(o.toByteArray())
    }

    /** 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする。 */
    private fun setHash(digests: List<ByteArray>): String {
        var t = BigInteger.ZERO
        for (d in digests) {
            val h = d.copyOf(16)
            t = t.add(BigInteger(1, h)).and(MASK128)
        }
        val s = t.toString(16)
        val sb = StringBuilder()
        for (i in s.length until 32) sb.append('0')
        return sb.append(s).toString()
    }

    /** 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする。 */
    private fun orderedHash(digests: List<ByteArray>): String {
        val o = ByteArrayOutputStream()
        for (d in digests) o.write(d, 0, d.size)
        return hex(sha256(o.toByteArray()), 16)
    }

    private fun normCell(c0: String, trim: Boolean, num: Boolean): String {
        var c = c0
        if (trim) c = strip(c)
        if (num) {
            if (strip(c).isEmpty()) return ""
            val d = MigrateCore.readNumber(c, 2)
            return fmtDec(d.v, d.s)
        }
        return c
    }

    private fun colnorm(rows: List<IRow>, col: Int, trim: Boolean, num: Boolean): List<String> {
        val out = ArrayList<String>()
        for (r in rows) {
            try {
                out.add(normCell(cell(r.cells, col), trim, num))
            } catch (e: IllegalArgumentException) {
                throw MigrateCore.at(e, r.idx.toString())
            }
        }
        return out
    }

    private class RowOpts(val header: Boolean, val trim: Boolean, val num: List<Int>, val cols: List<Int>?)

    private fun rowOpts(options: String, allowed: Array<String> = arrayOf("header", "trim", "num", "cols")): RowOpts {
        val o = MigrateCore.parseOpts(options, *allowed)
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val n = MigrateCore.optCols(o, "num", MAX_COLS)
        val cols = MigrateCore.optCols(o, "cols", MAX_COLS)
        return RowOpts(header, trim, n ?: ArrayList(), cols)
    }

    /** 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。 */
    private fun rowCells(row: List<String>, cols: List<Int>?, ncolsAll: Int, trim: Boolean, num: List<Int>, ri: Int): List<String> {
        val cs: List<Int> = cols ?: (1..ncolsAll).toList()
        val out = ArrayList<String>()
        var p = 0
        for (c in cs) {
            p++
            try {
                out.add(normCell(cell(row, c), trim, num.contains(p)))
            } catch (e: IllegalArgumentException) {
                throw MigrateCore.at(e, "$ri:$c")
            }
        }
        return out
    }

    private fun digests(table: List<List<String>>, h: Boolean, t: Boolean, num: List<Int>, cols: List<Int>?): List<ByteArray> {
        val rows = MigrateCore.dataRows(table, h)
        val w = MigrateCore.width(table)
        val out = ArrayList<ByteArray>()
        for (r in rows) out.add(rowDigest(rowCells(r.cells, cols, w, t, num, r.idx)))
        return out
    }

    private fun readColNums(rows: List<IRow>, col: Int, blankMode: Int): List<Dec> {
        val vals = ArrayList<Dec>()
        for (r in rows) {
            val c = cell(r.cells, col)
            if (strip(c).isEmpty()) {
                if (blankMode == 1) throw HikariKitError.invalid(r.idx.toString(), "不正な値です", ReconcileTotalsErrorCodes.BLANK_NUMBER)
                continue
            }
            try {
                vals.add(MigrateCore.readNumber(c, 0))
            } catch (e: IllegalArgumentException) {
                throw MigrateCore.at(e, r.idx.toString())
            }
        }
        return vals
    }

    private val CT_KINDS: List<String> = listOf("sum", "hash", "ordhash", "nonblank", "blank", "distinct")

    /** SHA-256 を 16 進で出す（UTF-8）。 */
    @JvmStatic
    fun sha256Hex(t: String): String {
        MigrateCore.surrogateFree(t)
        return hex(sha256(t.toByteArray(UTF8)), 32)
    }

    private fun cellDigests(vals: List<String>): List<ByteArray> {
        val out = ArrayList<ByteArray>()
        for (v in vals) out.add(cellDigest(v))
        return out
    }

    /** 列のハッシュ（行の順によらない）。 */
    @JvmStatic
    fun columnHash(table: List<List<String>>, col: Int, options: String): String {
        try {
            return columnHashImpl(table, col, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH, arrayOf<Any?>(table, col, options))
        }
    }

    private fun columnHashImpl(table: List<List<String>>, col: Int, options: String): String {
        MigrateCore.needCol(col)
        val o = MigrateCore.parseOpts(options, "header", "trim", "num")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val n = MigrateCore.optInt(o, "num", 0, 1, 0) == 1
        return setHash(cellDigests(colnorm(MigrateCore.dataRows(table, h), col, t, n)))
    }

    /** 列のハッシュ（行の順を含む）。 */
    @JvmStatic
    fun columnHashOrdered(table: List<List<String>>, col: Int, options: String): String {
        try {
            return columnHashOrderedImpl(table, col, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH_ORDERED, arrayOf<Any?>(table, col, options))
        }
    }

    private fun columnHashOrderedImpl(table: List<List<String>>, col: Int, options: String): String {
        MigrateCore.needCol(col)
        val o = MigrateCore.parseOpts(options, "header", "trim", "num")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val n = MigrateCore.optInt(o, "num", 0, 1, 0) == 1
        return orderedHash(cellDigests(colnorm(MigrateCore.dataRows(table, h), col, t, n)))
    }

    /** 1 行のハッシュ。 */
    @JvmStatic
    fun rowHash(cells: List<String>, options: String): String {
        try {
            return rowHashImpl(cells, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_ROW_HASH, arrayOf<Any?>(cells, options))
        }
    }

    private fun rowHashImpl(cells: List<String>, options: String): String {
        val o = MigrateCore.parseOpts(options, "trim", "num")
        val t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val n = MigrateCore.optCols(o, "num", MAX_COLS)
        val num: List<Int> = n ?: ArrayList()
        if (cells.size > MAX_COLS) throw HikariKitError.range("範囲の外です", ReconcileTotalsErrorCodes.ROW_TOO_WIDE)
        return hex(rowDigest(rowCells(cells, null, cells.size, t, num, 1)), 16)
    }

    /** 表のハッシュ（行の順によらない）。 */
    @JvmStatic
    fun tableHash(table: List<List<String>>, options: String): String {
        try {
            return tableHashImpl(table, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH, arrayOf<Any?>(table, options))
        }
    }

    private fun tableHashImpl(table: List<List<String>>, options: String): String {
        val o = rowOpts(options)
        return setHash(digests(table, o.header, o.trim, o.num, o.cols))
    }

    /** 表のハッシュ（行の順を含む）。 */
    @JvmStatic
    fun tableHashOrdered(table: List<List<String>>, options: String): String {
        try {
            return tableHashOrderedImpl(table, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH_ORDERED, arrayOf<Any?>(table, options))
        }
    }

    private fun tableHashOrderedImpl(table: List<List<String>>, options: String): String {
        val o = rowOpts(options)
        return orderedHash(digests(table, o.header, o.trim, o.num, o.cols))
    }

    /** 列の合計（小数も正確に）。 */
    @JvmStatic
    fun columnSum(table: List<List<String>>, col: Int, options: String): String {
        try {
            return columnSumImpl(table, col, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_SUM, arrayOf<Any?>(table, col, options))
        }
    }

    private fun columnSumImpl(table: List<List<String>>, col: Int, options: String): String {
        MigrateCore.needCol(col)
        val o = MigrateCore.parseOpts(options, "header", "blank")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val b = MigrateCore.optInt(o, "blank", 0, 1, 0)
        val t = MigrateCore.sumScaled(readColNums(MigrateCore.dataRows(table, h), col, b), true)
        return fmtDec(t.v, t.s)
    }

    private class Group {
        var n = 0
        val vs = ArrayList<Dec>()
    }

    /** キーごとの件数と合計（キー|件数|合計）。 */
    @JvmStatic
    fun groupTotals(table: List<List<String>>, kcol: Int, vcol: Int, options: String): List<List<String>> {
        try {
            return groupTotalsImpl(table, kcol, vcol, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_GROUP_TOTALS, arrayOf<Any?>(table, kcol, vcol, options))
        }
    }

    private fun groupTotalsImpl(table: List<List<String>>, kcol: Int, vcol: Int, options: String): List<List<String>> {
        MigrateCore.needCol(kcol)
        MigrateCore.needCol(vcol)
        val o = MigrateCore.parseOpts(options, "header", "trim")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val tr = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val rows = MigrateCore.dataRows(table, h)
        val groups = TreeMap<String, Group>(MigrateCore.CP_ORDER)
        var sc = 0
        for (r in rows) {
            var k = cell(r.cells, kcol)
            if (tr) k = strip(k)
            val g = groups.getOrPut(k) { Group() }
            g.n++
            val c = cell(r.cells, vcol)
            if (strip(c).isNotEmpty()) {
                val v: Dec
                try {
                    v = MigrateCore.readNumber(c, 0)
                } catch (e: IllegalArgumentException) {
                    throw MigrateCore.at(e, r.idx.toString())
                }
                g.vs.add(v)
                if (v.s > sc) sc = v.s
            }
        }
        if (sc > MigrateCore.MAX_SCALE_SUM) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SCALE_TOO_LARGE)
        val out = ArrayList<List<String>>()
        for ((k, g) in groups) {
            val vs = ArrayList(g.vs)
            vs.add(Dec(BigInteger.ZERO, sc))
            val tot = MigrateCore.sumScaled(vs, true)
            out.add(arrayListOf(k, g.n.toString(), fmtDec(tot.v, sc)))
        }
        return out
    }

    /** コントロールトータル（件数・合計・ハッシュ）を出す（列|種類|値）。 */
    @JvmStatic
    fun controlTotals(table: List<List<String>>, spec: String, options: String): List<List<String>> {
        try {
            return controlTotalsImpl(table, spec, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_CONTROL_TOTALS, arrayOf<Any?>(table, spec, options))
        }
    }

    private fun controlTotalsImpl(table: List<List<String>>, spec: String, options: String): List<List<String>> {
        // spec
        val so = MigrateCore.parseOpts(spec, "cols", "table")
        val icol = ArrayList<Int>()
        val ikind = ArrayList<String>()
        if (so.containsKey("cols")) {
            val parts = MigrateCore.splitStr(so["cols"]!!, ",")
            if (parts.size > MAX_COLS) throw HikariKitError.invalid("cols", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC)
            for (p in parts) {
                val cp = p.indexOf(':')
                val c = if (cp < 0) p else p.substring(0, cp)
                val k = if (cp < 0) "" else p.substring(cp + 1)
                if (!isDig(c) || c.length > 4 || c[0] == '0' || c.toInt() > MAX_COLS || !CT_KINDS.contains(k)) {
                    throw HikariKitError.invalid("cols", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC)
                }
                icol.add(c.toInt())
                ikind.add(k)
            }
        }
        val tk = so["table"]
        if (tk != null && tk != "hash" && tk != "ordhash") throw HikariKitError.invalid("table", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC)
        val o = rowOpts(options, arrayOf("header", "trim", "num"))
        val rows = MigrateCore.dataRows(table, o.header)
        val out = ArrayList<List<String>>()
        out.add(arrayListOf("0", "rows", rows.size.toString()))
        for (i in icol.indices) {
            val col = icol[i]
            val k = ikind[i]
            if (k == "sum") {
                val ts = MigrateCore.sumScaled(readColNums(rows, col, 0), true)
                out.add(arrayListOf(col.toString(), k, fmtDec(ts.v, ts.s)))
                continue
            }
            val vals = colnorm(rows, col, o.trim, o.num.contains(col))
            val v: String
            if (k == "hash") {
                v = setHash(cellDigests(vals))
            } else if (k == "ordhash") {
                v = orderedHash(cellDigests(vals))
            } else if (k == "nonblank") {
                var n = 0
                for (x in vals) {
                    if (strip(x).isNotEmpty()) n++
                }
                v = n.toString()
            } else if (k == "blank") {
                var n = 0
                for (x in vals) {
                    if (strip(x).isEmpty()) n++
                }
                v = n.toString()
            } else {
                val s = HashSet<String>()
                for (x in vals) {
                    if (strip(x).isNotEmpty()) s.add(x)
                }
                v = s.size.toString()
            }
            out.add(arrayListOf(col.toString(), k, v))
        }
        if (tk != null) { // tk は無いか、hash か ordhash（上で確かめ済み）
            val ds = digests(table, o.header, o.trim, o.num, null)
            out.add(arrayListOf("0", "table$tk", if (tk == "hash") setHash(ds) else orderedHash(ds)))
        }
        return out
    }

    private class TKey(val n: BigInteger, val kind: String) : Comparable<TKey> {
        override fun compareTo(other: TKey): Int {
            val c = n.compareTo(other.n)
            return if (c != 0) c else MigrateCore.cmp(kind, other.kind)
        }
    }

    /** 移行の前後のコントロールトータルを突き合わせる（列|種類|前|後|結果）。 */
    @JvmStatic
    fun compareTotals(a: List<List<String>>, b: List<List<String>>): List<List<String>> {
        try {
            return compareTotalsImpl(a, b)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COMPARE_TOTALS, arrayOf<Any?>(a, b))
        }
    }

    private fun compareTotalsImpl(a: List<List<String>>, b: List<List<String>>): List<List<String>> {
        val all = ArrayList<List<String>>(a)
        all.addAll(b)
        for (r in all) {
            if (r.size != 3) throw HikariKitError.shape("表の列の数が 3 ではありません") // 表の列の数が決まった形（列|種類|値）と違う
        }
        for (r in all) {
            if (!isDig(r[0])) throw HikariKitError.invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BAD_TOTAL_COLUMN)
        }
        val da = TreeMap<TKey, String>()
        val db = TreeMap<TKey, String>()
        for (r in a) da[TKey(BigInteger(r[0]), r[1])] = r[2]
        for (r in b) db[TKey(BigInteger(r[0]), r[1])] = r[2]
        val keys = TreeSet<TKey>(da.keys)
        keys.addAll(db.keys)
        val out = ArrayList<List<String>>()
        for (k in keys) {
            val ia = da.containsKey(k)
            val ib = db.containsKey(k)
            val col = k.n.toString()
            if (ia && ib) {
                val x = da[k]!!
                val y = db[k]!!
                var same = x == y
                if (!same && k.kind == "sum") {
                    same = try {
                        MigrateCore.decCmp(MigrateCore.readNumber(x, 0), MigrateCore.readNumber(y, 0)) == 0
                    } catch (e: IllegalArgumentException) {
                        false
                    }
                }
                out.add(arrayListOf(col, k.kind, x, y, if (same) "OK" else "NG"))
            } else if (ia) {
                out.add(arrayListOf(col, k.kind, da[k]!!, "", "前のみ"))
            } else {
                out.add(arrayListOf(col, k.kind, "", db[k]!!, "後のみ"))
            }
        }
        return out
    }

    private class RH(val row: Int, val hx: String)

    private fun digs(table: List<List<String>>, cols: List<Int>?, h: Boolean, t: Boolean, num: List<Int>): List<RH> {
        val w = MigrateCore.width(table)
        val out = ArrayList<RH>()
        for (r in MigrateCore.dataRows(table, h)) {
            out.add(RH(r.idx, hex(rowDigest(rowCells(r.cells, cols, w, t, num, r.idx)), 16)))
        }
        return out
    }

    private val BY_HASH: Comparator<RH> = Comparator { x, y ->
        val c = x.hx.compareTo(y.hx)
        if (c != 0) c else x.row.compareTo(y.row)
    }

    // 行の番号は 1 つの表の中で重ならないので、同じ番号の行はない
    private val BY_ROW: Comparator<RH> = Comparator { x, y -> x.row.compareTo(y.row) }

    /** 移行の前後で、相手のない行を特定する（前/後|行|ハッシュ）。 */
    @JvmStatic
    fun unmatchedRows(before: List<List<String>>, after: List<List<String>>, options: String): List<List<String>> {
        try {
            return unmatchedRowsImpl(before, after, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_UNMATCHED_ROWS, arrayOf<Any?>(before, after, options))
        }
    }

    private fun unmatchedRowsImpl(before: List<List<String>>, after: List<List<String>>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header", "trim", "num", "cols", "cols_b")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val n = MigrateCore.optCols(o, "num", MAX_COLS)
        val num: List<Int> = n ?: ArrayList()
        val ca = MigrateCore.optCols(o, "cols", MAX_COLS)
        var cb = MigrateCore.optCols(o, "cols_b", MAX_COLS)
        if (cb == null) cb = ca
        val da = digs(before, ca, h, t, num)
        val db = digs(after, cb, h, t, num)
        val sa = ArrayList(da)
        val sb = ArrayList(db)
        sa.sortWith(BY_HASH)
        sb.sortWith(BY_HASH)
        var i = 0
        var j = 0
        val ua = ArrayList<RH>()
        val ub = ArrayList<RH>()
        while (i < sa.size && j < sb.size) {
            val c = sa[i].hx.compareTo(sb[j].hx)
            if (c == 0) {
                i++
                j++
            } else if (c < 0) {
                ua.add(sa[i])
                i++
            } else {
                ub.add(sb[j])
                j++
            }
        }
        ua.addAll(sa.subList(i, sa.size))
        ub.addAll(sb.subList(j, sb.size))
        ua.sortWith(BY_ROW)
        ub.sortWith(BY_ROW)
        val out = ArrayList<List<String>>()
        for (r in ua) out.add(arrayListOf("前", r.row.toString(), r.hx))
        for (r in ub) out.add(arrayListOf("後", r.row.toString(), r.hx))
        return out
    }

    /** 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る。先頭行|末尾行|ハッシュ）。 */
    @JvmStatic
    fun blockHashes(table: List<List<String>>, size: Int, options: String): List<List<String>> {
        try {
            return blockHashesImpl(table, size, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_BLOCK_HASHES, arrayOf<Any?>(table, size, options))
        }
    }

    private fun blockHashesImpl(table: List<List<String>>, size: Int, options: String): List<List<String>> {
        if (size < 1) throw HikariKitError.invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BAD_BLOCK_SIZE)
        if (size > MAX_LEN * 10) throw HikariKitError.range("範囲の外です", ReconcileTotalsErrorCodes.BLOCK_SIZE_TOO_LARGE)
        val o = rowOpts(options)
        val rows = MigrateCore.dataRows(table, o.header)
        val w = MigrateCore.width(table)
        val out = ArrayList<List<String>>()
        var s = 0
        while (s < rows.size) {
            val e = minOf(rows.size.toLong(), s.toLong() + size).toInt()
            val ds = ArrayList<ByteArray>()
            for (k in s until e) {
                val r = rows[k]
                ds.add(rowDigest(rowCells(r.cells, o.cols, w, o.trim, o.num, r.idx)))
            }
            out.add(arrayListOf(rows[s].idx.toString(), rows[e - 1].idx.toString(), orderedHash(ds)))
            s += size
        }
        return out
    }
}
