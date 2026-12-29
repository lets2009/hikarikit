package com.mileagetechno.hikarikit.codemap

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LIST
import com.mileagetechno.hikarikit.migrate.MigrateCore.cell
import com.mileagetechno.hikarikit.migrate.MigrateCore.foldKey
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import java.util.TreeMap
import java.util.TreeSet

/**
 * コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id `codemap.map.*`）。
 * 表は「旧|新」の 2 列の行（足りない行は INVALID@map:行）。
 */
object CodeMap {
    private val REASONS_MAP: Array<String> = arrayOf(
        "", "旧コードが空です", "新コードが空です", "同じ行が重複しています",
        "同じ旧コードに別の新コードがあります（1対多）", "旧コードと新コードが同じです", "循環しています",
        "連鎖しています（新コードがさらに別のコードに変わります）",
    )

    private class Opts {
        var missing = 0
        var dup = 0
        var fold = 0
        var header = 0
        var blank = 0
        var unmatched = 0
        var dflt: String? = null
    }

    private fun mapOpts(options: String, vararg allowed: String): Opts {
        val o = MigrateCore.parseOpts(options, *allowed)
        val r = Opts()
        r.missing = MigrateCore.optInt(o, "missing", 0, 3, 0)
        r.dup = MigrateCore.optInt(o, "dup", 0, 2, 0)
        r.fold = MigrateCore.optInt(o, "fold", 0, 7, 0)
        r.header = MigrateCore.optInt(o, "header", 0, 1, 0)
        r.blank = MigrateCore.optInt(o, "blank", 0, 1, 0)
        r.unmatched = MigrateCore.optInt(o, "unmatched", 0, 2, 0)
        r.dflt = o["default"]
        if (r.missing == 3 && r.dflt == null) throw HikariKitError.invalid("default", "不正な値です", CodemapErrorCodes.MISSING_DEFAULT)
        return r
    }

    private val APPLY_OPTS: Array<String> = arrayOf("missing", "default", "dup", "fold", "header", "blank")

    private class Ent(val i: Int, val oldc: String, val newc: String)

    private fun loadMap(table: List<List<String>>, header: Int, label: String): List<Ent> {
        MigrateCore.checkTable(table)
        val out = ArrayList<Ent>()
        for (i in 1..table.size) {
            if (header == 1 && i == 1) continue
            val r = table[i - 1]
            if (r.size < 2) throw HikariKitError.invalid("$label:$i", "不正な値です", CodemapErrorCodes.SHORT_MAP_ROW)
            out.add(Ent(i, r[0], r[1]))
        }
        return out
    }

    private fun index(entries: List<Ent>, fold: Int): Map<String, MutableList<String>> {
        val idx = HashMap<String, MutableList<String>>()
        for (e in entries) {
            val k = foldKey(e.oldc, fold)
            idx.getOrPut(k) { ArrayList() }.add(e.newc)
        }
        return idx
    }

    private fun distinct(l: List<String>): Int = HashSet(l).size

    private fun lookup(code: String, idx: Map<String, List<String>>, o: Opts): String {
        if (o.blank == 1 && strip(code).isEmpty()) return code
        val key = foldKey(code, o.fold)
        val news = idx[key]
        if (news == null) {
            val m = o.missing
            if (m == 0) throw HikariKitError.invalid(null, "不正な値です", CodemapErrorCodes.CODE_NOT_FOUND)
            if (m == 1) return code
            if (m == 2) return ""
            return o.dflt!!
        }
        if (distinct(news) > 1) {
            if (o.dup == 0) throw HikariKitError.invalid(null, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING)
            return if (o.dup == 1) news[0] else news[news.size - 1]
        }
        return news[0]
    }

    private class Edge(val i: Int, val a: String, val b: String)

    /** 辺 旧→新（空・自分自身は除く）。 */
    private fun graph(entries: List<Ent>, fold: Int): List<Edge> {
        val out = ArrayList<Edge>()
        for (e in entries) {
            val a = foldKey(e.oldc, fold)
            val b = foldKey(e.newc, fold)
            if (strip(e.oldc).isNotEmpty() && strip(e.newc).isNotEmpty() && a != b) out.add(Edge(e.i, a, b))
        }
        return out
    }

    private class Scc {
        val comp = HashMap<String, Int>()
        val sizes = HashMap<Int, Int>()
    }

    /** 強連結成分（Tarjan・再帰なし）。 */
    private fun scc(edges: List<Edge>): Scc {
        val adj = HashMap<String, MutableList<String>>()
        for (e in edges) {
            adj.getOrPut(e.a) { ArrayList() }.add(e.b)
            if (!adj.containsKey(e.b)) adj[e.b] = ArrayList()
        }
        val index = HashMap<String, Int>()
        val low = HashMap<String, Int>()
        val onst = HashSet<String>()
        val res = Scc()
        val stack = ArrayList<String>()
        var counter = 0
        var ncomp = 0
        val roots = ArrayList(adj.keys)
        roots.sortWith(MigrateCore.CP_ORDER)
        for (root in roots) {
            if (index.containsKey(root)) continue
            val wv = ArrayList<String>()
            val wp = ArrayList<Int>()
            wv.add(root)
            wp.add(0)
            index[root] = counter
            low[root] = counter
            counter++
            stack.add(root)
            onst.add(root)
            while (wv.isNotEmpty()) {
                val top = wv.size - 1
                val v = wv[top]
                val pi = wp[top]
                val av = adj[v]!!
                if (pi < av.size) {
                    wp[top] = pi + 1
                    val w = av[pi]
                    if (!index.containsKey(w)) {
                        index[w] = counter
                        low[w] = counter
                        counter++
                        stack.add(w)
                        onst.add(w)
                        wv.add(w)
                        wp.add(0)
                    } else if (onst.contains(w)) {
                        low[v] = minOf(low[v]!!, index[w]!!)
                    }
                } else {
                    wv.removeAt(top)
                    wp.removeAt(top)
                    if (wv.isNotEmpty()) {
                        val u = wv[wv.size - 1]
                        low[u] = minOf(low[u]!!, low[v]!!)
                    }
                    if (low[v]!! == index[v]!!) {
                        var n = 0
                        while (true) {
                            val w = stack.removeAt(stack.size - 1)
                            onst.remove(w)
                            res.comp[w] = ncomp
                            n++
                            if (w == v) break
                        }
                        res.sizes[ncomp] = n
                        ncomp++
                    }
                }
            }
        }
        return res
    }

    private fun row(vararg cells: String): List<String> = ArrayList(cells.toList())

    /** 変換表のキーのゆれをそろえる。 */
    @JvmStatic
    fun normalizeKey(code: String, fold: Int): String {
        try {
            return normalizeKeyImpl(code, fold)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_NORMALIZE_KEY, arrayOf<Any?>(code, fold))
        }
    }

    private fun normalizeKeyImpl(code: String, fold: Int): String {
        if (fold < 0 || fold > 7) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        return foldKey(code, fold)
    }

    /** 旧コードを新コードに変える（見つからないときの扱いを選ぶ）。 */
    @JvmStatic
    fun apply(code: String, mp: List<List<String>>, options: String): String {
        try {
            return applyImpl(code, mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY, arrayOf<Any?>(code, mp, options))
        }
    }

    private fun applyImpl(code: String, mp: List<List<String>>, options: String): String {
        val o = mapOpts(options, *APPLY_OPTS)
        return lookup(code, index(loadMap(mp, o.header, "map"), o.fold), o)
    }

    /** コードの一覧をまとめて変える。 */
    @JvmStatic
    fun applyAll(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        try {
            return applyAllImpl(codes, mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY_ALL, arrayOf<Any?>(codes, mp, options))
        }
    }

    private fun applyAllImpl(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        val o = mapOpts(options, *APPLY_OPTS)
        if (codes.size > MAX_LIST) throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG)
        val idx = index(loadMap(mp, o.header, "map"), o.fold)
        val out = ArrayList<String>()
        var i = 0
        for (c in codes) {
            i++
            try {
                out.add(lookup(c, idx, o))
            } catch (e: IllegalArgumentException) {
                throw MigrateCore.at(e, i.toString())
            }
        }
        return out
    }

    /** 表の 1 列のコードを変える。 */
    @JvmStatic
    fun applyColumn(table: List<List<String>>, col: Int, mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return applyColumnImpl(table, col, mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY_COLUMN, arrayOf<Any?>(table, col, mp, options))
        }
    }

    private fun applyColumnImpl(table: List<List<String>>, col: Int, mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, *APPLY_OPTS)
        MigrateCore.needCol(col)
        // 変換表には header を付けない（header オプションはデータ表の見出し行）
        val idx = index(loadMap(mp, 0, "map"), o.fold)
        MigrateCore.checkTable(table)
        val out = ArrayList<List<String>>()
        for (ri in 1..table.size) {
            val r = ArrayList(table[ri - 1])
            if (!(o.header == 1 && ri == 1)) {
                val v: String
                try {
                    v = lookup(cell(r, col), idx, o)
                } catch (e: IllegalArgumentException) {
                    throw MigrateCore.at(e, "$ri:$col")
                }
                while (r.size < col) r.add("")
                r[col - 1] = v
            }
            out.add(r)
        }
        return out
    }

    private class Problem(val i: Int, val c: Int, val oldc: String, val newc: String)

    /** 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。 */
    @JvmStatic
    fun check(mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return checkImpl(mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_CHECK, arrayOf<Any?>(mp, options))
        }
    }

    private fun checkImpl(mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "fold", "header")
        val ent = loadMap(mp, o.header, "map")
        val fold = o.fold
        val problems = ArrayList<Problem>()
        val seen = HashSet<List<String>>()
        val newsOf = HashMap<String, MutableSet<String>>()
        for (e in ent) {
            val k = foldKey(e.oldc, fold)
            newsOf.getOrPut(k) { HashSet() }.add(foldKey(e.newc, fold))
        }
        val edges = graph(ent, fold)
        val sc = scc(edges)
        val outgoing = HashSet<String>()
        for (e in edges) outgoing.add(e.a)
        for (e in ent) {
            val ko = foldKey(e.oldc, fold)
            val kn = foldKey(e.newc, fold)
            val blankO = strip(e.oldc).isEmpty()
            val blankN = strip(e.newc).isEmpty()
            if (blankO) problems.add(Problem(e.i, 1, e.oldc, e.newc))
            if (blankN) problems.add(Problem(e.i, 2, e.oldc, e.newc))
            if (!blankO) {
                if (seen.contains(listOf(ko, kn))) problems.add(Problem(e.i, 3, e.oldc, e.newc))
                seen.add(listOf(ko, kn))
                if (newsOf[ko]!!.size > 1) problems.add(Problem(e.i, 4, e.oldc, e.newc))
            }
            if (!blankO && !blankN && ko == kn) problems.add(Problem(e.i, 5, e.oldc, e.newc))
            if (!blankO && !blankN && ko != kn) {
                val cko = sc.comp[ko]
                if (sc.sizes[cko]!! >= 2 && cko == sc.comp[kn]) {
                    problems.add(Problem(e.i, 6, e.oldc, e.newc))
                } else if (outgoing.contains(kn)) {
                    problems.add(Problem(e.i, 7, e.oldc, e.newc))
                }
            }
        }
        problems.sortWith(Comparator { a, b -> if (a.i != b.i) a.i.compareTo(b.i) else a.c.compareTo(b.c) })
        val out = ArrayList<List<String>>()
        for (p in problems) out.add(row(p.i.toString(), p.oldc, p.newc, p.c.toString(), REASONS_MAP[p.c]))
        return out
    }

    /** 変換表の循環を見つける（番号|コード）。 */
    @JvmStatic
    fun findCycles(mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return findCyclesImpl(mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_FIND_CYCLES, arrayOf<Any?>(mp, options))
        }
    }

    private fun findCyclesImpl(mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "fold", "header")
        val edges = graph(loadMap(mp, o.header, "map"), o.fold)
        val sc = scc(edges)
        val groups = LinkedHashMap<Int, MutableList<String>>()
        for ((k, v) in sc.comp) {
            if (sc.sizes[v]!! >= 2) groups.getOrPut(v) { ArrayList() }.add(k)
        }
        val ordered = ArrayList(groups.values)
        for (l in ordered) l.sortWith(MigrateCore.CP_ORDER)
        ordered.sortWith(Comparator { a, b -> MigrateCore.cmp(a[0], b[0]) })
        val out = ArrayList<List<String>>()
        var n = 0
        for (mem in ordered) {
            n++
            for (m in mem) out.add(row(n.toString(), m))
        }
        return out
    }

    /** 多対 1（別の旧コードが同じ新コードになる）を見つける（新|旧）。 */
    @JvmStatic
    fun manyToOne(mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return manyToOneImpl(mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_MANY_TO_ONE, arrayOf<Any?>(mp, options))
        }
    }

    private fun manyToOneImpl(mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "fold", "header")
        val byNew = TreeMap<String, TreeSet<String>>(MigrateCore.CP_ORDER)
        for (e in loadMap(mp, o.header, "map")) {
            byNew.getOrPut(e.newc) { TreeSet(MigrateCore.CP_ORDER) }.add(foldKey(e.oldc, o.fold))
        }
        val out = ArrayList<List<String>>()
        for ((k, v) in byNew) {
            if (v.size >= 2) {
                for (old in v) out.add(row(k, old))
            }
        }
        return out
    }

    /** 1 対多（同じ旧コードに別の新コードがある）を見つける（旧|新）。 */
    @JvmStatic
    fun oneToMany(mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return oneToManyImpl(mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_ONE_TO_MANY, arrayOf<Any?>(mp, options))
        }
    }

    private fun oneToManyImpl(mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "fold", "header")
        val byOld = TreeMap<String, TreeSet<String>>(MigrateCore.CP_ORDER)
        for (e in loadMap(mp, o.header, "map")) {
            byOld.getOrPut(foldKey(e.oldc, o.fold)) { TreeSet(MigrateCore.CP_ORDER) }.add(e.newc)
        }
        val out = ArrayList<List<String>>()
        for ((k, v) in byOld) {
            if (v.size >= 2) {
                for (n in v) out.add(row(k, n))
            }
        }
        return out
    }

    /** 新から旧への表にひっくり返す。 */
    @JvmStatic
    fun invert(mp: List<List<String>>, options: String): List<List<String>> {
        try {
            return invertImpl(mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_INVERT, arrayOf<Any?>(mp, options))
        }
    }

    private fun invertImpl(mp: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "dup", "header")
        val order = ArrayList<String>()
        val olds = HashMap<String, MutableList<String>>()
        for (e in loadMap(mp, o.header, "map")) {
            if (strip(e.oldc).isEmpty() || strip(e.newc).isEmpty()) throw HikariKitError.invalid("map:" + e.i, "不正な値です", CodemapErrorCodes.BLANK_CODE_IN_MAP)
            var l = olds[e.newc]
            if (l == null) {
                l = ArrayList()
                olds[e.newc] = l
                order.add(e.newc)
            }
            if (!l.contains(e.oldc)) {
                l.add(e.oldc)
                if (l.size > 1 && o.dup == 0) throw HikariKitError.invalid("map:" + e.i, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING)
            }
        }
        val out = ArrayList<List<String>>()
        for (n in order) {
            val l = olds[n]!!
            out.add(row(n, if (o.dup != 2) l[0] else l[l.size - 1]))
        }
        return out
    }

    /** 変換表に無いコード（抜け）を探す。 */
    @JvmStatic
    fun unmapped(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        try {
            return unmappedImpl(codes, mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_UNMAPPED, arrayOf<Any?>(codes, mp, options))
        }
    }

    private fun unmappedImpl(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        val o = mapOpts(options, "fold", "header")
        if (codes.size > MAX_LIST) throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG)
        val keys = HashSet<String>()
        for (e in loadMap(mp, o.header, "map")) keys.add(foldKey(e.oldc, o.fold))
        val out = ArrayList<String>()
        val seen = HashSet<String>()
        for (c in codes) {
            val k = foldKey(c, o.fold)
            if (!keys.contains(k) && !seen.contains(k)) {
                seen.add(k)
                out.add(k)
            }
        }
        return out
    }

    /** 使われていない旧コードを探す。 */
    @JvmStatic
    fun unused(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        try {
            return unusedImpl(codes, mp, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_UNUSED, arrayOf<Any?>(codes, mp, options))
        }
    }

    private fun unusedImpl(codes: List<String>, mp: List<List<String>>, options: String): List<String> {
        val o = mapOpts(options, "fold", "header")
        if (codes.size > MAX_LIST) throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG)
        val used = HashSet<String>()
        for (c in codes) used.add(foldKey(c, o.fold))
        val out = ArrayList<String>()
        val seen = HashSet<String>()
        for (e in loadMap(mp, o.header, "map")) {
            val k = foldKey(e.oldc, o.fold)
            if (!used.contains(k) && !seen.contains(k)) {
                seen.add(k)
                out.add(k)
            }
        }
        return out
    }

    /** 2 つの変換表をつなぐ（旧→中間→新）。 */
    @JvmStatic
    fun compose(a: List<List<String>>, b: List<List<String>>, options: String): List<List<String>> {
        try {
            return composeImpl(a, b, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_COMPOSE, arrayOf<Any?>(a, b, options))
        }
    }

    private fun composeImpl(a: List<List<String>>, b: List<List<String>>, options: String): List<List<String>> {
        val o = mapOpts(options, "unmatched", "dup", "fold")
        val idx = index(loadMap(b, 0, "b"), o.fold)
        val out = ArrayList<List<String>>()
        for (e in loadMap(a, 0, "a")) {
            val news = idx[foldKey(e.newc, o.fold)]
            if (news == null) {
                if (o.unmatched == 0) continue
                if (o.unmatched == 1) {
                    out.add(row(e.oldc, e.newc))
                    continue
                }
                throw HikariKitError.invalid("a:" + e.i, "不正な値です", CodemapErrorCodes.UNMATCHED_MIDDLE)
            }
            if (distinct(news) > 1) {
                if (o.dup == 0) throw HikariKitError.invalid("a:" + e.i, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING)
                out.add(row(e.oldc, if (o.dup == 1) news[0] else news[news.size - 1]))
            } else {
                out.add(row(e.oldc, news[0]))
            }
        }
        return out
    }
}
