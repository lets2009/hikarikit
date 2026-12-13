package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.stats.Stats

/** stats モジュール（hikarikit.stats）の関数。 */
object StatsFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("stats.basic.count", "list:string", "int") { a -> Stats.count(strs(a, 0)) }
        r.add("stats.basic.sum", "list:string", "string") { a -> Stats.sum(strs(a, 0)) }
        r.add("stats.basic.min", "list:string", "string") { a -> Stats.min(strs(a, 0)) }
        r.add("stats.basic.max", "list:string", "string") { a -> Stats.max(strs(a, 0)) }
        r.add("stats.basic.range", "list:string", "string") { a -> Stats.range(strs(a, 0)) }
        r.add("stats.basic.mean", "list:string int enum", "string") { a -> Stats.mean(strs(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("stats.basic.median", "list:string int enum", "string") { a -> Stats.median(strs(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("stats.basic.mode", "list:string enum", "string") { a -> Stats.mode(strs(a, 0), argI(a, 1)) }
        r.add("stats.basic.modes", "list:string", "list:string") { a -> Stats.modes(strs(a, 0)) }
        r.add("stats.basic.quantile", "list:string string enum int enum", "string") { a ->
            Stats.quantile(strs(a, 0), argS(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("stats.basic.iqr", "list:string enum int enum", "string") { a ->
            Stats.iqr(strs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("stats.basic.variance", "list:string enum int enum", "string") { a ->
            Stats.variance(strs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("stats.basic.stddev", "list:string enum int enum", "string") { a ->
            Stats.stddev(strs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("stats.basic.covariance", "list:string list:string enum int enum", "string") { a ->
            Stats.covariance(strs(a, 0), strs(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("stats.basic.weighted_mean", "list:string list:string int enum", "string") { a ->
            Stats.weightedMean(strs(a, 0), strs(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("stats.basic.sqrt", "string int enum", "string") { a -> Stats.sqrt(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("stats.basic.round", "string int enum", "string") { a -> Stats.round(argS(a, 0), argI(a, 1), argI(a, 2)) }
    }
}
