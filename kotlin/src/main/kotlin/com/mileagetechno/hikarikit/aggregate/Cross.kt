package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.aggregate.AggUtil.colDec
import com.mileagetechno.hikarikit.aggregate.AggUtil.sortedCp
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.ck
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.needRows
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/** クロス集計（aggregate.cross.*）。 */
object Cross {
    private val KNOWN = listOf("agg", "order", "total", "label")

    @JvmStatic
    internal fun orderKeys(keysInOrder: Collection<String>, order: String): List<String> =
        if (order == "first") ArrayList(keysInOrder) else sortedCp(keysInOrder)

    private fun f(v: BigInteger, isSum: Boolean, s: Int): String = if (isSum) fmtAns(v, s) else ck(v).toString()

    /**
     * 表 [行キー, 列キー, 金額] のクロス集計。先頭行が見出し、total=1 なら合計の行と列を足す。
     * spec: agg（sum か count。既定 sum）・order（first か asc。既定 first）・total（既定 0）・label（合計の見出し。既定「合計」）。
     */
    @JvmStatic
    fun crosstab(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return crosstabImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_CROSS_CROSSTAB, arrayOf<Any?>(table, spec))
        }
    }

    private fun crosstabImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val rows = needRows(table)
        val sp = Spec.parse(spec, KNOWN, emptyList<String>())
        val agg = sp["agg"] ?: "sum"
        val order = sp["order"] ?: "first"
        val total = Spec.specInt(sp, "total", 0L, 1L, 0L).toInt()
        val label = sp["label"] ?: "合計"
        if (agg != "sum" && agg != "count") throw HikariKitError.invalid("agg", "agg は sum か count です", AggregateErrorCodes.BAD_AGG)
        if (order != "first" && order != "asc") throw HikariKitError.invalid("order", "order は first か asc です", AggregateErrorCodes.BAD_ORDER)
        val isSum = agg == "sum"
        for (r in rows) {
            if (r.size < (if (isSum) 3 else 2)) throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT)
        }
        val xs: List<BigInteger>
        val s: Int
        if (isSum) {
            val l = colDec(rows, 2)
            xs = l.xs
            s = l.s
        } else {
            xs = rows.map { BigInteger.ZERO }
            s = 0
        }
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) return out
        val rk = LinkedHashSet<String>()
        val ckeys0 = LinkedHashSet<String>()
        for (r in rows) {
            rk.add(r[0])
            ckeys0.add(r[1])
        }
        val rkeys = orderKeys(rk, order)
        val ckeys = orderKeys(ckeys0, order)
        val cell = HashMap<String, HashMap<String, BigInteger>>()
        for (i in rows.indices) {
            val r = rows[i]
            var m = cell[r[0]]
            if (m == null) {
                m = HashMap()
                cell[r[0]] = m
            }
            val old = m[r[1]]
            m[r[1]] = (old ?: BigInteger.ZERO).add(if (isSum) xs[i] else BigInteger.ONE)
        }
        val head = ArrayList<String>()
        head.add("")
        head.addAll(ckeys)
        if (total != 0) head.add(label)
        out.add(head)
        val coltot = Array<BigInteger>(ckeys.size) { BigInteger.ZERO }
        var grand = BigInteger.ZERO
        for (rkey in rkeys) {
            val line = ArrayList<String>()
            line.add(rkey)
            var rt = BigInteger.ZERO
            val m = cell[rkey]!! // rkeys は cell の鍵そのもの
            for (j in ckeys.indices) {
                val v = m[ckeys[j]] ?: BigInteger.ZERO
                line.add(f(v, isSum, s))
                rt = rt.add(v)
                coltot[j] = coltot[j].add(v)
            }
            grand = grand.add(rt)
            if (total != 0) line.add(f(rt, isSum, s))
            out.add(line)
        }
        if (total != 0) {
            val line = ArrayList<String>()
            line.add(label)
            for (v in coltot) line.add(f(v, isSum, s))
            line.add(f(grand, isSum, s))
            out.add(line)
        }
        return out
    }
}
