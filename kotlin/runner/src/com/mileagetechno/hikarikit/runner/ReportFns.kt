package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.report.Break
import com.mileagetechno.hikarikit.report.Format
import com.mileagetechno.hikarikit.report.Page

/** report モジュール（hikarikit.report）の関数。python/runner/runner.py の表と同じ。 */
object ReportFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    private fun ints(a: Array<Any?>, k: Int): List<Int> = (a[k] as List<*>).map { (it as Number).toInt() }

    @JvmStatic
    fun register(r: Reg) {
        r.add("report.break.insert_totals", "table string", "table") { a -> Break.insertTotals(argTable(a, 0), argS(a, 1)) }
        r.add("report.break.break_levels", "table string", "list:int") { a -> Break.breakLevels(argTable(a, 0), argS(a, 1)) }
        r.add("report.break.running_total", "table string", "list:string") { a -> Break.runningTotal(argTable(a, 0), argS(a, 1)) }
        r.add("report.page.breaks", "list:string int string", "list:int") { a -> Page.breaks(strs(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("report.page.numbers", "list:string int string", "list:int") { a -> Page.numbers(strs(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("report.page.carry", "list:string list:int", "table") { a -> Page.carry(strs(a, 0), ints(a, 1)) }
        r.add("report.format.blank_repeats", "table string", "table") { a -> Format.blankRepeats(argTable(a, 0), argS(a, 1)) }
        r.add("report.format.display_width", "string", "int") { a -> Format.displayWidth(argS(a, 0)) }
        r.add("report.format.fit", "string int enum enum", "string") { a -> Format.fit(argS(a, 0), argI(a, 1), argI(a, 2), argI(a, 3)) }
        r.add("report.format.amount", "string int enum bool bool", "string") { a ->
            Format.amount(argS(a, 0), argI(a, 1), argI(a, 2), argB(a, 3), argB(a, 4))
        }
    }
}
