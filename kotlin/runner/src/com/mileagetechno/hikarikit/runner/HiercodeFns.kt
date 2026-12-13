package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.hiercode.HierCode

/** hiercode モジュール（hikarikit.hiercode）の関数。python/runner/runner.py の表と同じ。 */
object HiercodeFns {
    private fun strs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

    @JvmStatic
    fun register(r: Reg) {
        r.add("hiercode.code.validate", "string string", "bool") { a -> HierCode.validate(argS(a, 0), argS(a, 1)) }
        r.add("hiercode.code.level", "string string", "int") { a -> HierCode.level(argS(a, 0), argS(a, 1)) }
        r.add("hiercode.code.segments", "string string", "list:string") { a -> HierCode.segments(argS(a, 0), argS(a, 1)) }
        r.add("hiercode.code.join", "list:string string", "string") { a -> HierCode.join(strs(a, 0), argS(a, 1)) }
        r.add("hiercode.code.parent", "string string", "string") { a -> HierCode.parent(argS(a, 0), argS(a, 1)) }
        r.add("hiercode.code.ancestors", "string string", "list:string") { a -> HierCode.ancestors(argS(a, 0), argS(a, 1)) }
        r.add("hiercode.code.is_ancestor", "string string string", "bool") { a -> HierCode.isAncestor(argS(a, 0), argS(a, 1), argS(a, 2)) }
        r.add("hiercode.code.sort", "list:string string", "list:string") { a -> HierCode.sort(strs(a, 0), argS(a, 1)) }
        r.add("hiercode.code.to_table", "list:string string", "table") { a -> HierCode.toTable(strs(a, 0), argS(a, 1)) }
        r.add("hiercode.code.from_table", "table string", "table") { a -> HierCode.fromTable(argTable(a, 0), argS(a, 1)) }
        r.add("hiercode.code.next_sibling", "list:string string string enum", "string") { a ->
            HierCode.nextSibling(strs(a, 0), argS(a, 1), argS(a, 2), argI(a, 3))
        }
    }
}
