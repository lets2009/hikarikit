package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.tsugo.Combination
import com.mileagetechno.hikarikit.tsugo.Match
import com.mileagetechno.hikarikit.tsugo.MatchRow

/** 突合モジュールの関数。 */
object TsugoFns {
    private fun reconcile(a: Array<Any?>): List<List<String>> =
        Match.reconcile(argTable(a, 0), argTable(a, 1), argS(a, 2)).map { it.toList() }

    private fun summary(a: Array<Any?>): String =
        Match.summary(argTable(a, 0).map { MatchRow(it[0], 0, 0, "") })

    @Suppress("UNCHECKED_CAST")
    private fun find(a: Array<Any?>): String {
        val amounts = (a[0] as List<Any?>).map { (it as Number).toLong() }
        return Combination.find(amounts, argL(a, 1), argS(a, 2)).joinToString("|")
    }

    @JvmStatic
    fun register(r: Reg) {
        r.add("tsugo.match.reconcile", "table table string", "table") { a -> reconcile(a) }
        r.add("tsugo.match.summary", "table", "string") { a -> summary(a) }
        r.add("tsugo.combination.find", "list:long long string", "string") { a -> find(a) }
    }
}
