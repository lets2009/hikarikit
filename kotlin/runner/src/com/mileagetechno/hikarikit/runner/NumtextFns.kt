package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.numtext.Fixed
import com.mileagetechno.hikarikit.numtext.Format
import com.mileagetechno.hikarikit.numtext.Kanji
import com.mileagetechno.hikarikit.numtext.Parse

/** numtext モジュール（hikarikit.numtext）の関数。 */
object NumtextFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("numtext.parse.amount", "string enum", "long") { a -> Parse.amount(argS(a, 0), argI(a, 1)) }
        r.add("numtext.parse.fixed", "string int enum", "long") { a -> Parse.fixed(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("numtext.kanji.parse", "string", "long") { a -> Kanji.parse(argS(a, 0)) }
        r.add("numtext.kanji.to_positional", "long", "string") { a -> Kanji.toPositional(argL(a, 0)) }
        r.add("numtext.format.fixed", "long int bool", "string") { a -> Format.fixed(argL(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("numtext.format.negative", "long enum", "string") { a -> Format.negative(argL(a, 0), argI(a, 1)) }
        r.add("numtext.format.man_oku", "long enum", "string") { a -> Format.manOku(argL(a, 0), argI(a, 1)) }
        r.add("numtext.format.to_unit", "long enum int enum", "long") { a -> Format.toUnit(argL(a, 0), argI(a, 1), argI(a, 2), argI(a, 3)) }
        r.add("numtext.format.from_unit", "long int enum enum", "long") { a -> Format.fromUnit(argL(a, 0), argI(a, 1), argI(a, 2), argI(a, 3)) }
        r.add("numtext.fixed.rescale", "long int int enum", "long") { a -> Fixed.rescale(argL(a, 0), argI(a, 1), argI(a, 2), argI(a, 3)) }
    }
}
