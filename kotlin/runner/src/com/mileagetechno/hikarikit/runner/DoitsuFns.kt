package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.doitsu.Cluster
import com.mileagetechno.hikarikit.doitsu.Score

/** 同一判定モジュールの関数。 */
object DoitsuFns {
    @Suppress("UNCHECKED_CAST")
    private fun row(a: Array<Any?>, k: Int): List<String> = (a[k] as List<Any?>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("doitsu.score.pair", "list:string list:string string", "string") { a ->
            Score.pair(row(a, 0), row(a, 1), argS(a, 2)).toString()
        }
        r.add("doitsu.cluster.group", "table string", "table") { a ->
            Cluster.group(argTable(a, 0), argS(a, 1)).map { it.toList() }
        }
        r.add("doitsu.cluster.pairs", "table string", "table") { a ->
            Cluster.pairs(argTable(a, 0), argS(a, 1)).map { it.toList() }
        }
    }
}
