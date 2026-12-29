package com.mileagetechno.hikarikit.validate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS
import com.mileagetechno.hikarikit.migrate.MigrateCore.cell
import com.mileagetechno.hikarikit.migrate.MigrateCore.fmtDec
import com.mileagetechno.hikarikit.migrate.MigrateCore.foldKey
import com.mileagetechno.hikarikit.migrate.MigrateCore.isDig
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import java.math.BigInteger
import java.util.TreeMap

/** 表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id `validate.table.*`）。 */
object TableCheck {
    // 文字列の == を並べると Kotlin が文字列の switch にして、あり得ない分岐を作るので、集合で調べる
    private val CMP_KIND_LIST: List<String> = listOf("le", "lt", "eq", "ne") // 並びは 181〜184 の番号の順
    private val CMP_KINDS: Set<String> = hashSetOf("le", "lt", "eq", "ne")
    private fun row(vararg cells: String): MutableList<String> = ArrayList(cells.toList())

    private fun keyCols(cols: List<String>): List<Int> {
        if (cols.isEmpty() || cols.size > 20) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_KEY_COLUMNS)
        val out = ArrayList<Int>()
        for (c in cols) {
            if (!isDig(c) || c.length > 4 || c[0] == '0' || c.toInt() > MAX_COLS || out.contains(c.toInt())) {
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_KEY_COLUMNS)
            }
            out.add(c.toInt())
        }
        return out
    }

    /** 表を検査の定義で検査して、誤りの一覧（行|列|理由の番号|日本語|値）を返す。 */
    @JvmStatic
    fun check(table: List<List<String>>, rules: List<List<String>>, options: String): List<List<String>> {
        try {
            return checkImpl(table, rules, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK, arrayOf<Any?>(table, rules, options))
        }
    }

    private fun checkImpl(table: List<List<String>>, rules: List<List<String>>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header", "trim", "nulls", "all", "max_errors")
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val nulls = MigrateCore.optInt(o, "nulls", 0, 1, 0) == 1
        val allf = MigrateCore.optInt(o, "all", 0, 1, 0) == 1
        val maxe = MigrateCore.optInt(o, "max_errors", 1, 10000000, 1000000)
        val cols = RuleCheck.prepRules(rules)
        MigrateCore.checkTable(table)
        val out = ArrayList<List<String>>()
        for (ri in 1..table.size) {
            if (header && ri == 1) continue
            val r = table[ri - 1]
            for ((col, uses) in cols) {
                val raw = cell(r, col)
                val v = if (trim) strip(raw) else raw
                val blank = if (nulls) MigrateCore.isBlank(v) else strip(v).isEmpty()
                for (u in uses) {
                    val code = RuleCheck.reasonOfKind(u.kind)
                    val bad: Boolean = if (u.kind == "required") {
                        blank
                    } else if (blank) {
                        continue
                    } else {
                        !RuleCheck.runRuleSafe(u.kind, v, u.params)
                    }
                    if (bad) {
                        out.add(row(ri.toString(), col.toString(), code.toString(), RuleCheck.reasonOf(code), raw))
                        if (out.size >= maxe) return out
                        if (!allf) break
                        if (u.kind == "required") break
                    }
                }
            }
        }
        return out
    }

    /** 誤りの一覧を理由ごとに数える（番号|日本語|件数）。 */
    @JvmStatic
    fun summary(errors: List<List<String>>): List<List<String>> {
        try {
            return summaryImpl(errors)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_SUMMARY, arrayOf<Any?>(errors))
        }
    }

    private fun summaryImpl(errors: List<List<String>>): List<List<String>> {
        for (r in errors) {
            if (r.size != 5) throw HikariKitError.shape("表の列の数が 5 ではありません") // 誤りの一覧は 行|列|番号|理由|値 の 5 列
        }
        val cnt = TreeMap<BigInteger, Int>()
        for (r in errors) {
            if (!isDig(r[2])) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_ERROR_LIST)
            val k = BigInteger(r[2])
            cnt[k] = (cnt[k] ?: 0) + 1
        }
        val out = ArrayList<List<String>>()
        for ((k, v) in cnt) {
            val reason = if (k.bitLength() < 31) RuleCheck.reasonOf(k.toInt()) else ""
            out.add(row(k.toString(), reason, v.toString()))
        }
        return out
    }

    private fun keyOf(cs: List<String>, fold: Int): List<String> {
        val k = ArrayList<String>()
        for (x in cs) k.add(foldKey(x, fold))
        return k
    }

    private fun allBlank(cs: List<String>): Boolean {
        for (x in cs) {
            if (strip(x).isNotEmpty()) return false
        }
        return true
    }

    private fun join(sep: String, l: List<String>): String = l.joinToString(sep)

    private fun joinInts(sep: String, l: List<Int>): String = l.joinToString(sep) { it.toString() }

    /** キーの重複を見つける（行|先の行|キーの値…）。 */
    @JvmStatic
    fun findDuplicates(table: List<List<String>>, keys: List<String>, options: String): List<List<String>> {
        try {
            return findDuplicatesImpl(table, keys, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_FIND_DUPLICATES, arrayOf<Any?>(table, keys, options))
        }
    }

    private fun findDuplicatesImpl(table: List<List<String>>, keys: List<String>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header", "fold", "skip_blank")
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val fold = MigrateCore.optInt(o, "fold", 0, 7, 0)
        val skip = MigrateCore.optInt(o, "skip_blank", 0, 1, 0) == 1
        val kc = keyCols(keys)
        val seen = HashMap<List<String>, Int>()
        val out = ArrayList<List<String>>()
        for (r in MigrateCore.dataRows(table, header)) {
            val cs = ArrayList<String>()
            for (c in kc) cs.add(cell(r.cells, c))
            if (skip && allBlank(cs)) continue
            val k = keyOf(cs, fold)
            val prev = seen[k]
            if (prev != null) {
                val x = row(r.idx.toString(), prev.toString())
                x.addAll(cs)
                out.add(x)
            } else {
                seen[k] = r.idx
            }
        }
        return out
    }

    /** コードが別の表にあるか調べる（参照の検査）。 */
    @JvmStatic
    fun checkRef(
        table: List<List<String>>,
        cols: List<String>,
        ref: List<List<String>>,
        refcols: List<String>,
        options: String,
    ): List<List<String>> {
        try {
            return checkRefImpl(table, cols, ref, refcols, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_REF, arrayOf<Any?>(table, cols, ref, refcols, options))
        }
    }

    private fun checkRefImpl(table: List<List<String>>, cols: List<String>, ref: List<List<String>>, refcols: List<String>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header", "ref_header", "fold", "skip_blank")
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val rheader = MigrateCore.optInt(o, "ref_header", 0, 1, 0) == 1
        val fold = MigrateCore.optInt(o, "fold", 0, 7, 0)
        val skip = MigrateCore.optInt(o, "skip_blank", 0, 1, 1) == 1
        val kc = keyCols(cols)
        val rc = keyCols(refcols)
        if (kc.size != rc.size) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.KEY_COLUMN_COUNT_MISMATCH)
        val keys = HashSet<List<String>>()
        for (r in MigrateCore.dataRows(ref, rheader)) {
            val cs = ArrayList<String>()
            for (c in rc) cs.add(foldKey(cell(r.cells, c), fold))
            keys.add(cs)
        }
        val out = ArrayList<List<String>>()
        for (r in MigrateCore.dataRows(table, header)) {
            val cs = ArrayList<String>()
            for (c in kc) cs.add(cell(r.cells, c))
            if (skip && allBlank(cs)) continue
            if (!keys.contains(keyOf(cs, fold))) {
                out.add(row(r.idx.toString(), joinInts("+", kc), "191", RuleCheck.reasonOf(191), join(",", cs)))
            }
        }
        return out
    }

    // ---- 行の間の検査
    private val ROW_KINDS: List<String> = listOf("le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany")

    private class RowRule(val kind: String, val cols: List<Int>, val extra: String?)

    private fun col(x: String, w: String): Int {
        if (!isDig(x) || x.length > 4 || x[0] == '0' || x.toInt() > MAX_COLS) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
        return x.toInt()
    }

    private fun cols(r: List<String>, from: Int, w: String): List<Int> {
        val out = ArrayList<Int>()
        for (i in from until r.size) out.add(col(r[i], w))
        return out
    }

    private fun prepRowRules(rr: List<List<String>>): List<RowRule> {
        if (rr.size > 10000) throw HikariKitError.range("範囲の外です", ValidateErrorCodes.TOO_MANY_RULES)
        val out = ArrayList<RowRule>()
        var i = 0
        for (r in rr) {
            i++
            val w = "rules:$i"
            if (r.isEmpty() || !ROW_KINDS.contains(r[0])) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
            val k = r[0]
            if (CMP_KINDS.contains(k)) {
                if ((r.size != 3 && r.size != 4) || (r.size == 4 && r[3] != "n" && r[3] != "d" && r[3] != "s")) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
                }
                val c = ArrayList<Int>()
                c.add(col(r[1], w))
                c.add(col(r[2], w))
                out.add(RowRule(k, c, if (r.size == 4) r[3] else "n"))
            } else if (k == "sumeq") {
                if (r.size < 3) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
                out.add(RowRule(k, cols(r, 1, w), null))
            } else if (k == "prodeq") {
                if (r.size != 4) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
                out.add(RowRule(k, cols(r, 1, w), null))
            } else if (k == "reqif") {
                if (r.size != 4) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
                val c = ArrayList<Int>()
                c.add(col(r[1], w))
                c.add(col(r[3], w))
                out.add(RowRule(k, c, r[2]))
            } else {
                if (r.size < 3) throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
                out.add(RowRule(k, cols(r, 1, w), null))
            }
        }
        return out
    }

    /** 比べるための値。n は [Dec]・d と s は文字列。読めなければ null。 */
    private fun readCmp(v: String, t: String): Any? {
        if (t == "n") {
            var d: Dec? = null
            MigrateCore.own { d = MigrateCore.readNumber(v, 0) }
            return d
        }
        if (t == "d") return RuleCheck.dateIso(v)
        return v
    }

    private fun cmpVals(a: Any, b: Any, t: String): Int {
        if (t == "n") return MigrateCore.decCmp(a as Dec, b as Dec)
        return MigrateCore.cmp(a as String, b as String)
    }

    /** 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。 */
    @JvmStatic
    fun checkRows(table: List<List<String>>, rr: List<List<String>>, options: String): List<List<String>> {
        try {
            return checkRowsImpl(table, rr, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_ROWS, arrayOf<Any?>(table, rr, options))
        }
    }

    private fun checkRowsImpl(table: List<List<String>>, rr: List<List<String>>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header", "trim")
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val rules = prepRowRules(rr)
        val out = ArrayList<List<String>>()
        for (r in MigrateCore.dataRows(table, header)) {
            for (ru in rules) {
                val vals = ArrayList<String>()
                for (c in ru.cols) {
                    val v = cell(r.cells, c)
                    vals.add(if (trim) strip(v) else v)
                }
                val k = ru.kind
                var code = 0
                if (CMP_KINDS.contains(k)) {
                    val a = vals[0]
                    val b = vals[1]
                    if (strip(a).isEmpty() || strip(b).isEmpty()) continue
                    val x = readCmp(a, ru.extra!!)
                    val y = readCmp(b, ru.extra)
                    if (x == null || y == null) {
                        code = 185
                    } else {
                        val c = cmpVals(x, y, ru.extra)
                        // 3 つ以上の文字列の == を else if で並べると文字列の switch になるので、番号（le 0・lt 1・eq 2・ne 3）で分ける
                        val ki = CMP_KIND_LIST.indexOf(k)
                        val bad = if (ki == 0) c > 0 else if (ki == 1) c >= 0 else if (ki == 2) c != 0 else c == 0
                        if (bad) code = 181 + ki
                    }
                } else if (k == "sumeq") {
                    if (strip(vals[0]).isEmpty()) continue
                    var tot = Dec(BigInteger.ZERO, 0)
                    val parts = ArrayList<Dec>()
                    val e = MigrateCore.own {
                        tot = MigrateCore.readNumber(vals[0], 0)
                        for (i in 1 until vals.size) {
                            if (strip(vals[i]).isNotEmpty()) parts.add(MigrateCore.readNumber(vals[i], 0))
                        }
                    }
                    if (e != null) {
                        out.add(errRow(r.idx, ru.cols, 185, vals))
                        continue
                    }
                    parts.add(Dec(BigInteger.ZERO, 0))
                    val s = MigrateCore.sumScaled(parts, false)
                    if (MigrateCore.decCmp(tot, s) != 0) code = 186
                } else if (k == "prodeq") {
                    var anyBlank = false
                    for (v in vals) {
                        if (strip(v).isEmpty()) anyBlank = true
                    }
                    if (anyBlank) continue
                    var tot = Dec(BigInteger.ZERO, 0)
                    var a = tot
                    var b = tot
                    val e = MigrateCore.own {
                        tot = MigrateCore.readNumber(vals[0], 0)
                        a = MigrateCore.readNumber(vals[1], 0)
                        b = MigrateCore.readNumber(vals[2], 0)
                    }
                    if (e != null) {
                        out.add(errRow(r.idx, ru.cols, 185, vals))
                        continue
                    }
                    if (MigrateCore.decCmp(tot.v, tot.s, a.v.multiply(b.v), a.s + b.s) != 0) code = 187
                } else if (k == "reqif") {
                    if (vals[0] == ru.extra && strip(vals[1]).isEmpty()) code = 188
                } else if (allBlank(vals)) {
                    code = 189
                }
                if (code != 0) out.add(errRow(r.idx, ru.cols, code, vals))
            }
        }
        return out
    }

    private fun errRow(ri: Int, cols: List<Int>, code: Int, vals: List<String>): List<String> =
        row(ri.toString(), joinInts("+", cols), code.toString(), RuleCheck.reasonOf(code), join(",", vals))

    private fun specCol(o: Map<String, String>, name: String): Int {
        val v = o[name]!!
        if (!isDig(v) || v.length > 4 || v[0] == '0' || v.toInt() > MAX_COLS) throw HikariKitError.invalid(name, "不正な値です", ValidateErrorCodes.BAD_SUM_COLUMN)
        return v.toInt()
    }

    private fun keyStr(r: List<String>, c: Int, trim: Boolean): String {
        val v = cell(r, c)
        return if (trim) strip(v) else v
    }

    /** 合計が明細の和と合うか調べる。 */
    @JvmStatic
    fun checkSum(detail: List<List<String>>, totals: List<List<String>>, spec: String): List<List<String>> {
        try {
            return checkSumImpl(detail, totals, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_SUM, arrayOf<Any?>(detail, totals, spec))
        }
    }

    private fun checkSumImpl(detail: List<List<String>>, totals: List<List<String>>, spec: String): List<List<String>> {
        val o = MigrateCore.parseOptsReq(
            spec,
            arrayOf("key", "value", "tkey", "tvalue", "header", "total_header", "trim"),
            "key", "value", "tkey", "tvalue",
        )
        val kcol = specCol(o, "key")
        val vcol = specCol(o, "value")
        val tkcol = specCol(o, "tkey")
        val tvcol = specCol(o, "tvalue")
        val h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val th = MigrateCore.optInt(o, "total_header", 0, 1, 0) == 1
        val trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1
        val sums = HashMap<String, MutableList<Dec>>()
        val badRows = ArrayList<Int>()
        val drows = MigrateCore.dataRows(detail, h)
        for (r in drows) {
            val k = keyStr(r.cells, kcol, trim)
            val v = cell(r.cells, vcol)
            val l = sums.getOrPut(k) { ArrayList() }
            if (strip(v).isEmpty()) continue
            if (MigrateCore.own { l.add(MigrateCore.readNumber(v, 0)) } != null) badRows.add(r.idx)
        }
        val out203 = ArrayList<List<String>>()
        for (ri in badRows) {
            out203.add(row(ri.toString(), vcol.toString(), "203", RuleCheck.reasonOf(203), cell(detail[ri - 1], vcol)))
        }
        val tkeys = HashSet<String>()
        val e201 = ArrayList<List<String>>()
        val t203 = ArrayList<List<String>>()
        for (r in MigrateCore.dataRows(totals, th)) {
            val k = keyStr(r.cells, tkcol, trim)
            tkeys.add(k)
            val tv = cell(r.cells, tvcol)
            if (strip(tv).isEmpty()) continue
            var t = Dec(BigInteger.ZERO, 0)
            if (MigrateCore.own { t = MigrateCore.readNumber(tv, 0) } != null) {
                t203.add(row(r.idx.toString(), tvcol.toString(), "203", RuleCheck.reasonOf(203), tv))
                continue
            }
            val l = ArrayList<Dec>()
            val prev = sums[k]
            if (prev != null) l.addAll(prev)
            l.add(Dec(BigInteger.ZERO, 0))
            val s = MigrateCore.sumScaled(l, false)
            if (MigrateCore.decCmp(t, s) != 0) {
                e201.add(row(r.idx.toString(), tvcol.toString(), "201", RuleCheck.reasonOf(201), tv + "/" + fmtDec(s.v, s.s)))
            }
        }
        val e202 = ArrayList<List<String>>()
        for (r in drows) {
            if (!tkeys.contains(keyStr(r.cells, kcol, trim))) {
                e202.add(row(r.idx.toString(), kcol.toString(), "202", RuleCheck.reasonOf(202), cell(r.cells, kcol)))
            }
        }
        val out = ArrayList<List<String>>(e201)
        out.addAll(e202)
        out.addAll(out203)
        out.addAll(t203)
        return out
    }
}
