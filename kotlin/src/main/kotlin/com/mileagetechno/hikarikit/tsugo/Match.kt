package com.mileagetechno.hikarikit.tsugo

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.nayose.Nayose

/** 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。 */
object Match {
    private val KINDS = listOf("text", "amount", "date", "number")
    private val STATUSES = listOf("MATCH", "DIFF", "LEFT", "RIGHT", "BAD")
    private val COLS = Regex("([1-9][0-9]{0,8}):([1-9][0-9]{0,8})")
    private val TOL = Regex("0|[1-9][0-9]{0,17}")
    private val NORM = Regex("0|[1-9][0-9]{0,2}")
    private val INT = Regex("-?[0-9]{1,18}")
    private val DATE = Regex("([0-9]{4})-([0-9]{2})-([0-9]{2})")

    private fun bad(code: String, msg: String) = HikariKitTsugoException(msg, code)

    private class Cmp(val left: Int, val right: Int, val kind: String, val tol: Long)

    private class Spec(val keys: List<IntArray>, val cmps: List<Cmp>, val norm: Int, val best: Boolean)

    private fun parseSpec(spec: String): Spec {
        val seen = HashMap<String, String>()
        for (part in spec.split(";")) {
            val i = part.indexOf('=')
            if (i < 0) throw bad(TsugoErrorCodes.SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ")
            val name = part.substring(0, i)
            if (!(name == "key" || name == "cmp" || name == "norm" || name == "match") || seen.containsKey(name)) {
                throw bad(TsugoErrorCodes.BAD_SPEC_NAME, "spec の名前が不正です: $name")
            }
            seen[name] = part.substring(i + 1)
        }
        val keyText = seen["key"] ?: throw bad(TsugoErrorCodes.MISSING_KEY, "spec に key がありません")
        val keys = ArrayList<IntArray>()
        for (x in keyText.split(",")) {
            val m = COLS.matchEntire(x) ?: throw bad(TsugoErrorCodes.BAD_KEY, "key の列の組が不正です")
            keys.add(intArrayOf(m.groupValues[1].toInt(), m.groupValues[2].toInt()))
        }
        val cmps = ArrayList<Cmp>()
        val cmpText = seen["cmp"]
        if (cmpText != null) {
            for (x in cmpText.split(",")) {
                val f = x.split(":")
                if (f.size != 4 || f[2] !in KINDS || !TOL.matches(f[3])) throw bad(TsugoErrorCodes.BAD_CMP, "cmp の項目が不正です")
                val m = COLS.matchEntire(f[0] + ":" + f[1]) ?: throw bad(TsugoErrorCodes.BAD_CMP, "cmp の列の組が不正です")
                val tol = f[3].toLong()
                if ((f[2] == "text" || f[2] == "number") && tol != 0L) throw bad(TsugoErrorCodes.BAD_CMP, "text・number の許容は 0")
                cmps.add(Cmp(m.groupValues[1].toInt(), m.groupValues[2].toInt(), f[2], tol))
            }
        }
        var norm = 0
        val normText = seen["norm"]
        if (normText != null) {
            if (!NORM.matches(normText) || normText.toInt() > 255) throw bad(TsugoErrorCodes.BAD_NORM, "norm は 0〜255")
            norm = normText.toInt()
        }
        val match = seen["match"] ?: "order"
        if (!(match == "order" || match == "best")) throw bad(TsugoErrorCodes.BAD_MATCH_MODE, "match は order か best")
        return Spec(keys, cmps, norm, match == "best")
    }

    /** 整数に読めればその値、読めなければ null。 */
    private fun readInt(s: String): Long? = if (INT.matches(s)) s.toLong() else null

    /** 暦の日付 → 通し日数（整数だけ。グレゴリオ暦）。 */
    private fun daysFromCivil(year: Long, m: Int, d: Int): Long {
        val y = if (m <= 2) year - 1 else year
        val era = Math.floorDiv(y, 400L)
        val yoe = y - era * 400
        val doy = (153L * (if (m > 2) m - 3 else m + 9) + 2) / 5 + d - 1
        val doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /** YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ null。 */
    private fun readDate(s: String): Long? {
        val m = DATE.matchEntire(s) ?: return null
        val y = m.groupValues[1].toInt()
        val mo = m.groupValues[2].toInt()
        val d = m.groupValues[3].toInt()
        if (y < 1 || mo < 1 || mo > 12) return null
        val leap = java.time.Year.isLeap(y.toLong())
        val dim = intArrayOf(31, if (leap) 29 else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
        if (d < 1 || d > dim[mo - 1]) return null
        return daysFromCivil(y.toLong(), mo, d)
    }

    private fun cell(row: List<String>, c: Int): String = if (c <= row.size) row[c - 1] else ""

    private fun nz(s: String, norm: Int): String = if (norm != 0) Nayose.normalizeText(s, norm) else s

    private fun keyOf(row: List<String>, sp: Spec, side: Int): List<String>? {
        val v = ArrayList<String>()
        for (k in sp.keys) {
            val c = nz(cell(row, k[side]), sp.norm)
            if (c.isEmpty()) return null
            v.add(c)
        }
        return v
    }

    /** 組 1 つの評価結果。 */
    private class Eval(val status: String, val cols: List<Int>, val cost: Int, val left: Int, val right: Int)

    private fun evaluate(lrow: List<String>, rrow: List<String>, sp: Spec, li: Int, ri: Int): Eval {
        val bad = ArrayList<Int>()
        val diff = ArrayList<Int>()
        var n = 0
        for (c in sp.cmps) {
            n++
            val a = cell(lrow, c.left)
            val b = cell(rrow, c.right)
            if (c.kind == "text") {
                if (nz(a, sp.norm) != nz(b, sp.norm)) diff.add(n)
                continue
            }
            val x: Long?
            val y: Long?
            if (c.kind == "date") {
                x = readDate(a)
                y = readDate(b)
            } else {
                x = readInt(a)
                y = readInt(b)
            }
            if (x == null || y == null) {
                bad.add(n)
            } else if (Math.abs(x - y) > c.tol) {
                diff.add(n)
            }
        }
        if (bad.isNotEmpty()) return Eval("BAD", bad, bad.size + diff.size, li, ri)
        if (diff.isNotEmpty()) return Eval("DIFF", diff, diff.size, li, ri)
        return Eval("MATCH", ArrayList(), 0, li, ri)
    }

    /**
     * left・right（文字列の表）を spec に従って突き合わせる。
     *
     * @throws HikariKitTsugoException spec が不正、列の番号が表の幅を超えるとき
     */
    fun reconcile(left: List<List<String>>, right: List<List<String>>, spec: String): List<MatchRow> {
        try {
            return reconcileImpl(left, right, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_MATCH_RECONCILE, arrayOf<Any?>(left, right, spec))
        }
    }

    private fun reconcileImpl(left: List<List<String>>, right: List<List<String>>, spec: String): List<MatchRow> {
        val sp = parseSpec(spec)
        val tables = listOf(left, right)
        for (side in 0..1) {
            val tbl = tables[side]
            if (tbl.isEmpty()) continue
            var width = 0
            for (r in tbl) width = Math.max(width, r.size)
            for (k in sp.keys) if (k[side] > width) throw bad(TsugoErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています")
            for (c in sp.cmps) if ((if (side == 0) c.left else c.right) > width) throw bad(TsugoErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています")
        }
        val lkeys = ArrayList<List<String>?>()
        val rkeys = ArrayList<List<String>?>()
        val lby = HashMap<List<String>, MutableList<Int>>()
        val rby = HashMap<List<String>, MutableList<Int>>()
        for (i in left.indices) {
            val k = keyOf(left[i], sp, 0)
            lkeys.add(k)
            if (k != null) lby.getOrPut(k) { ArrayList() }.add(i + 1)
        }
        for (j in right.indices) {
            val k = keyOf(right[j], sp, 1)
            rkeys.add(k)
            if (k != null) rby.getOrPut(k) { ArrayList() }.add(j + 1)
        }
        val pairs = HashMap<Int, Eval>()
        val usedRight = HashSet<Int>()
        for ((key, ls) in lby) {
            val rs = rby[key] ?: continue
            val chosen = ArrayList<Eval>()
            if (!sp.best) {
                for (t in 0 until Math.min(ls.size, rs.size)) {
                    chosen.add(evaluate(left[ls[t] - 1], right[rs[t] - 1], sp, ls[t], rs[t]))
                }
            } else {
                val all = ArrayList<Eval>()
                for (l in ls) for (r in rs) all.add(evaluate(left[l - 1], right[r - 1], sp, l, r))
                all.sortWith(compareBy<Eval>({ it.cost }, { it.left }, { it.right }))
                val ul = HashSet<Int>()
                val ur = HashSet<Int>()
                for (ev in all) {
                    if (!ul.contains(ev.left) && !ur.contains(ev.right)) {
                        ul.add(ev.left)
                        ur.add(ev.right)
                        chosen.add(ev)
                    }
                }
            }
            for (ev in chosen) {
                pairs[ev.left] = ev
                usedRight.add(ev.right)
            }
        }
        val out = ArrayList<MatchRow>()
        for (i in 1..left.size) {
            val ev = pairs[i]
            if (lkeys[i - 1] == null) {
                out.add(MatchRow("BAD", i, 0, ""))
            } else if (ev != null) {
                out.add(MatchRow(ev.status, i, ev.right, ev.cols.joinToString(",")))
            } else {
                out.add(MatchRow("LEFT", i, 0, ""))
            }
        }
        for (j in 1..right.size) {
            if (rkeys[j - 1] == null) {
                out.add(MatchRow("BAD", 0, j, ""))
            } else if (!usedRight.contains(j)) {
                out.add(MatchRow("RIGHT", 0, j, ""))
            }
        }
        return out
    }

    /**
     * 結果を数えて `MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数` にする。
     *
     * @throws HikariKitTsugoException 知らない状態があるとき
     */
    fun summary(result: List<MatchRow>): String {
        try {
            return summaryImpl(result)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_MATCH_SUMMARY, arrayOf<Any?>(result))
        }
    }

    private fun summaryImpl(result: List<MatchRow>): String {
        val counts = IntArray(STATUSES.size)
        for (r in result) {
            val i = STATUSES.indexOf(r.status)
            if (i < 0) throw bad(TsugoErrorCodes.BAD_STATUS, "状態が不正です")
            counts[i]++
        }
        return STATUSES.indices.joinToString("|") { STATUSES[it] + " " + counts[it] }
    }
}
