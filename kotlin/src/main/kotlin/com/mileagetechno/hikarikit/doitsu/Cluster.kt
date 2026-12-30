package com.mileagetechno.hikarikit.doitsu

import com.mileagetechno.hikarikit.ComErrorDetail

/** 1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。 */
object Cluster {
    /** しきい値以上の組（i < j、0 始まり）。 */
    private class Edge(val i: Int, val j: Int, val score: Int, val per: IntArray)

    private class Prepared(val spec: Score.Spec, val norms: List<Score.NormRow>, val edges: List<Edge>)

    private fun blockKey(kind: String, v: String, n: Int): String? {
        val nv = Score.normalize(kind, v)
        if (nv.isEmpty()) return null
        if (kind == "phone") return if (nv.length > n) nv.substring(nv.length - n) else nv
        val cps = nv.codePointCount(0, nv.length)
        return if (cps > n) nv.substring(0, nv.offsetByCodePoints(0, n)) else nv
    }

    /** 比べる組（i < j、0 始まり）を (i, j) の昇順の long（i を上位 32 ビット）で返す。 */
    private fun candidates(rows: List<List<String>>, sp: Score.Spec): LongArray {
        val n = rows.size
        if (sp.block.isEmpty()) {
            val total = n.toLong() * (n - 1) / 2
            if (total > sp.maxPairs) throw Score.bad(DoitsuErrorCodes.TOO_MANY_PAIRS, "比べる組の数が max_pairs を超えています")
            val out = LongArray(total.toInt())
            var k = 0
            for (i in 0 until n) for (j in i + 1 until n) out[k++] = (i.toLong() shl 32) or j.toLong()
            return out
        }
        val pairs = HashSet<Long>()
        for (b in sp.block) {
            val buckets = HashMap<String, ArrayList<Int>>()
            for (i in 0 until n) {
                val k = blockKey(b.kind, Score.cell(rows[i], b.col), b.num)
                if (k != null) buckets.getOrPut(k) { ArrayList() }.add(i)
            }
            for (idx in buckets.values) {
                for (x in idx.indices) {
                    for (y in x + 1 until idx.size) {
                        pairs.add((idx[x].toLong() shl 32) or idx[y].toLong())
                        if (pairs.size > sp.maxPairs) throw Score.bad(DoitsuErrorCodes.TOO_MANY_PAIRS, "比べる組の数が max_pairs を超えています")
                    }
                }
            }
        }
        val out = pairs.toLongArray()
        out.sort()
        return out
    }

    private fun prepare(rows: List<List<String>>, spec: String): Prepared {
        val sp = Score.parseSpec(spec, "fields", "threshold", "block", "max_pairs")
        if (rows.isNotEmpty()) {
            var w = 0
            for (r in rows) w = maxOf(w, r.size)
            for (f in sp.fields) if (f.col > w) throw Score.bad(DoitsuErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています")
            for (f in sp.block) if (f.col > w) throw Score.bad(DoitsuErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています")
        }
        val norms = rows.map { Score.NormRow(it, sp.fields) }
        val edges = ArrayList<Edge>()
        for (c in candidates(rows, sp)) {
            val i = (c ushr 32).toInt()
            val j = (c and 0xFFFFFFFFL).toInt()
            val per = IntArray(sp.fields.size)
            val s = Score.score(norms[i], norms[j], sp.fields, per)
            if (s >= sp.threshold) edges.add(Edge(i, j, s, per))
        }
        return Prepared(sp, norms, edges)
    }

    private fun find(parent: IntArray, x0: Int): Int {
        var x = x0
        while (parent[x] != x) {
            parent[x] = parent[parent[x]]
            x = parent[x]
        }
        return x
    }

    /** 表 [rows] の各件をまとまりに束ね、件番号の順に [GroupRow] を返す。 */
    fun group(rows: List<List<String>>, spec: String): List<GroupRow> {
        try {
            return groupImpl(rows, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_CLUSTER_GROUP, arrayOf<Any?>(rows, spec))
        }
    }

    private fun groupImpl(rows: List<List<String>>, spec: String): List<GroupRow> {
        val p = prepare(rows, spec)
        val n = rows.size
        val parent = IntArray(n) { it }
        val bestScore = IntArray(n)
        val bestWith = IntArray(n) { -1 }
        for (e in p.edges) {
            val ri = find(parent, e.i)
            val rj = find(parent, e.j)
            if (ri != rj) {
                if (ri < rj) parent[rj] = ri else parent[ri] = rj
            }
            for (k in 0 until 2) {
                val a = if (k == 0) e.i else e.j
                val b = if (k == 0) e.j else e.i
                if (bestWith[a] < 0 || e.score > bestScore[a] || (e.score == bestScore[a] && b < bestWith[a])) {
                    bestScore[a] = e.score
                    bestWith[a] = b
                }
            }
        }
        val out = ArrayList<GroupRow>()
        val per = IntArray(p.spec.fields.size)
        for (i in 0 until n) {
            val rep = find(parent, i)
            val rs = if (rep == i) 100 else Score.score(p.norms[i], p.norms[rep], p.spec.fields, per)
            if (bestWith[i] < 0) out.add(GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0))
            else out.add(GroupRow(i + 1, rep + 1, rep + 1, rs, bestWith[i] + 1, bestScore[i]))
        }
        return out
    }

    /** 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に [PairRow] で返す。 */
    fun pairs(rows: List<List<String>>, spec: String): List<PairRow> {
        try {
            return pairsImpl(rows, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_CLUSTER_PAIRS, arrayOf<Any?>(rows, spec))
        }
    }

    private fun pairsImpl(rows: List<List<String>>, spec: String): List<PairRow> {
        val p = prepare(rows, spec)
        return p.edges.map { PairRow(it.i + 1, it.j + 1, it.score, Score.detail(p.spec.fields, it.per)) }
    }
}
