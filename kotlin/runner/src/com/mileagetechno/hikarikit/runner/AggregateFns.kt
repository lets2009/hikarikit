package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.aggregate.Age
import com.mileagetechno.hikarikit.aggregate.Cross
import com.mileagetechno.hikarikit.aggregate.Group
import com.mileagetechno.hikarikit.aggregate.Histogram
import com.mileagetechno.hikarikit.aggregate.Period

/** aggregate モジュール（hikarikit.aggregate）の関数。 */
object AggregateFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("aggregate.period.period_of", "string enum string", "string") { a -> Period.periodOf(argS(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("aggregate.period.list_periods", "string string enum string", "list:string") { a ->
            Period.listPeriods(argS(a, 0), argS(a, 1), argI(a, 2), argS(a, 3))
        }
        r.add("aggregate.period.by_period", "table enum string", "table") { a -> Period.byPeriod(argTable(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("aggregate.age.age_band", "int int int", "string") { a -> Age.ageBand(argI(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("aggregate.age.by_age_band", "list:string string int int", "table") { a ->
            Age.byAgeBand(strs(a, 0), argS(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("aggregate.histogram.bins", "list:string string", "table") { a -> Histogram.bins(strs(a, 0), argS(a, 1)) }
        r.add("aggregate.histogram.class_of", "string string string int", "list:string") { a ->
            Histogram.classOf(argS(a, 0), argS(a, 1), argS(a, 2), argI(a, 3))
        }
        r.add("aggregate.cross.crosstab", "table string", "table") { a -> Cross.crosstab(argTable(a, 0), argS(a, 1)) }
        r.add("aggregate.group.group_by", "table string", "table") { a -> Group.groupBy(argTable(a, 0), argS(a, 1)) }
    }
}
