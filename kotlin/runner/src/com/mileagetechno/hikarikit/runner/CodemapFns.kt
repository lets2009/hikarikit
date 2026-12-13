package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.codemap.CodeMap

/** codemap モジュール（hikarikit.codemap）の関数。 */
object CodemapFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("codemap.map.apply", "string table string", "string") { a -> CodeMap.apply(argS(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("codemap.map.apply_all", "list:string table string", "list:string") { a ->
            CodeMap.applyAll(argStrs(a, 0), argTable(a, 1), argS(a, 2))
        }
        r.add("codemap.map.apply_column", "table int table string", "table") { a ->
            CodeMap.applyColumn(argTable(a, 0), argI(a, 1), argTable(a, 2), argS(a, 3))
        }
        r.add("codemap.map.check", "table string", "table") { a -> CodeMap.check(argTable(a, 0), argS(a, 1)) }
        r.add("codemap.map.compose", "table table string", "table") { a -> CodeMap.compose(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("codemap.map.find_cycles", "table string", "table") { a -> CodeMap.findCycles(argTable(a, 0), argS(a, 1)) }
        r.add("codemap.map.invert", "table string", "table") { a -> CodeMap.invert(argTable(a, 0), argS(a, 1)) }
        r.add("codemap.map.many_to_one", "table string", "table") { a -> CodeMap.manyToOne(argTable(a, 0), argS(a, 1)) }
        r.add("codemap.map.normalize_key", "string int", "string") { a -> CodeMap.normalizeKey(argS(a, 0), argI(a, 1)) }
        r.add("codemap.map.one_to_many", "table string", "table") { a -> CodeMap.oneToMany(argTable(a, 0), argS(a, 1)) }
        r.add("codemap.map.unmapped", "list:string table string", "list:string") { a ->
            CodeMap.unmapped(argStrs(a, 0), argTable(a, 1), argS(a, 2))
        }
        r.add("codemap.map.unused", "list:string table string", "list:string") { a ->
            CodeMap.unused(argStrs(a, 0), argTable(a, 1), argS(a, 2))
        }
    }
}
