package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.aggregate.AggUtil.colDec
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.DIG_FRAC
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec
import com.mileagetechno.hikarikit.bizcore.Scaled.needRows
import com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/** キーごとの集計（aggregate.group.*）。 */
object Group {
    private val KNOWN = listOf("order", "digits", "mode")

    /**
     * 表 [キー, 金額] をキーごとに集計して [キー, 件数, 合計, 最小, 最大, 平均] を返す。
     * spec: order（first は初めて出た順・asc は昇順。既定 first）・digits（既定 2）・mode（既定 1）。
     */
    @JvmStatic
    fun groupBy(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return groupByImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_GROUP_GROUP_BY, arrayOf<Any?>(table, spec))
        }
    }

    private fun groupByImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val rows = needRows(table)
        val sp = Spec.parse(spec, KNOWN, emptyList<String>())
        val order = sp["order"] ?: "first"
        val d = Spec.specInt(sp, "digits", 0L, DIG_FRAC.toLong(), 2L).toInt()
        val m = Spec.specInt(sp, "mode", 0L, 3L, 1L).toInt()
        if (order != "first" && order != "asc") throw HikariKitError.invalid("order", "order は first か asc です", AggregateErrorCodes.BAD_ORDER)
        val l = colDec(rows, 1)
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) return out
        val g = LinkedHashMap<String, ArrayList<BigInteger>>()
        for (i in rows.indices) {
            val key = rows[i][0]
            var v = g[key]
            if (v == null) {
                v = ArrayList()
                g[key] = v
            }
            v.add(l.xs[i])
        }
        for (key in Cross.orderKeys(g.keys, order)) {
            val v = g[key]!!
            var t = BigInteger.ZERO
            for (x in v) t = t.add(x)
            out.add(
                arrayListOf(
                    key, v.size.toString(), fmtAns(t, l.s),
                    fmtDec(v.minOrNull()!!, l.s), fmtDec(v.maxOrNull()!!, l.s),
                    fmtDec(scaledDiv(t, BigInteger.valueOf(v.size.toLong()), l.s, d, m), d),
                ),
            )
        }
        return out
    }
}
