package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.ranking.Abc
import com.mileagetechno.hikarikit.ranking.Rank

/** ranking モジュール（hikarikit.ranking）の関数。 */
object RankingFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("ranking.rank.rank", "list:string enum enum", "list:string") { a -> Rank.rank(strs(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("ranking.rank.rank_table", "table enum enum", "table") { a -> Rank.rankTable(argTable(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("ranking.rank.top_n", "table int enum bool", "table") { a ->
            Rank.topN(argTable(a, 0), argI(a, 1), argI(a, 2), argB(a, 3))
        }
        r.add("ranking.rank.percent_rank", "list:string string int enum", "string") { a ->
            Rank.percentRank(strs(a, 0), argS(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("ranking.rank.deviation_score", "list:string int enum", "list:string") { a ->
            Rank.deviationScore(strs(a, 0), argI(a, 1), argI(a, 2))
        }
        r.add("ranking.abc.classify", "table string", "table") { a -> Abc.classify(argTable(a, 0), argS(a, 1)) }
        r.add("ranking.abc.summary", "table int enum", "table") { a -> Abc.summary(argTable(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("ranking.abc.pareto_count", "list:string string", "int") { a -> Abc.paretoCount(strs(a, 0), argS(a, 1)) }
    }
}
