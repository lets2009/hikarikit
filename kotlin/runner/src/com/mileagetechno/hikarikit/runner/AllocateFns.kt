package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.allocate.Average
import com.mileagetechno.hikarikit.allocate.Price
import com.mileagetechno.hikarikit.allocate.Split

/** allocate モジュール（hikarikit.allocate）の関数。 */
object AllocateFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("allocate.split.by_ratio", "long list:long enum", "list:long") { a -> Split.byRatio(argL(a, 0), argLongs(a, 1), argI(a, 2)) }
        r.add("allocate.split.equal", "long int enum", "list:long") { a -> Split.equal(argL(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("allocate.split.discount", "list:long long enum", "list:long") { a -> Split.discount(argLongs(a, 0), argL(a, 1), argI(a, 2)) }
        r.add("allocate.split.tax_to_lines", "list:long int enum enum", "table") { a ->
            Split.taxToLines(argLongs(a, 0), argI(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("allocate.price.line_total", "string string enum", "long") { a -> Price.lineTotal(argS(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("allocate.price.apply_rate", "long string enum", "long") { a -> Price.applyRate(argL(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("allocate.price.discount", "long enum string enum", "long") { a -> Price.discount(argL(a, 0), argI(a, 1), argS(a, 2), argI(a, 3)) }
        r.add("allocate.price.margin_to_markup", "string int enum", "string") { a -> Price.marginToMarkup(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("allocate.price.markup_to_margin", "string int enum", "string") { a -> Price.markupToMargin(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("allocate.price.price_from_cost", "long enum string enum", "long") { a ->
            Price.priceFromCost(argL(a, 0), argI(a, 1), argS(a, 2), argI(a, 3))
        }
        r.add("allocate.average.weighted", "list:string list:string int enum", "string") { a ->
            Average.weighted(argStrs(a, 0), argStrs(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("allocate.average.moving", "table int enum", "table") { a -> Average.moving(argTable(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("allocate.average.total", "table string int enum", "list:string") { a ->
            Average.total(argTable(a, 0), argS(a, 1), argI(a, 2), argI(a, 3))
        }
    }
}
