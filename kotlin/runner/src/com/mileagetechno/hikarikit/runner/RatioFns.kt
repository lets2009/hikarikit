package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.ratio.Rate
import com.mileagetechno.hikarikit.ratio.Series

/** ratio モジュール（hikarikit.ratio）の関数。 */
object RatioFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("ratio.rate.percent", "string string enum int enum", "string") { a ->
            Rate.percent(argS(a, 0), argS(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("ratio.rate.share", "list:string int enum", "list:string") { a -> Rate.share(strs(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("ratio.rate.share_fit", "list:string int", "list:string") { a -> Rate.shareFit(strs(a, 0), argI(a, 1)) }
        r.add("ratio.rate.growth", "string string int enum", "string") { a -> Rate.growth(argS(a, 0), argS(a, 1), argI(a, 2), argI(a, 3)) }
        r.add("ratio.rate.achievement", "string string string int enum", "string") { a ->
            Rate.achievement(argS(a, 0), argS(a, 1), argS(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("ratio.rate.contribution", "list:string list:string enum int enum", "list:string") { a ->
            Rate.contribution(strs(a, 0), strs(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("ratio.rate.series_change", "table int int enum", "table") { a ->
            Rate.seriesChange(argTable(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("ratio.series.moving_average", "list:string int int int enum", "list:string") { a ->
            Series.movingAverage(strs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("ratio.series.cumulative", "list:string", "list:string") { a -> Series.cumulative(strs(a, 0)) }
        r.add("ratio.series.cumulative_share", "list:string int enum", "list:string") { a ->
            Series.cumulativeShare(strs(a, 0), argI(a, 1), argI(a, 2))
        }
        r.add("ratio.series.index", "list:string int int enum", "list:string") { a ->
            Series.index(strs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
    }
}
