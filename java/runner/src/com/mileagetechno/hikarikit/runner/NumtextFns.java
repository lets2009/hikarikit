package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.numtext.Fixed;
import com.mileagetechno.hikarikit.numtext.Format;
import com.mileagetechno.hikarikit.numtext.Kanji;
import com.mileagetechno.hikarikit.numtext.Parse;

/** numtext モジュール（hikarikit.numtext）の関数。 */
public final class NumtextFns {
    private NumtextFns() {
    }

    public static void register(Reg r) {
        r.add("numtext.parse.amount", "string enum", "long", a -> Parse.amount(s(a, 0), i(a, 1)));
        r.add("numtext.parse.fixed", "string int enum", "long", a -> Parse.fixed(s(a, 0), i(a, 1), i(a, 2)));
        r.add("numtext.kanji.parse", "string", "long", a -> Kanji.parse(s(a, 0)));
        r.add("numtext.kanji.to_positional", "long", "string", a -> Kanji.toPositional(l(a, 0)));
        r.add("numtext.format.fixed", "long int bool", "string", a -> Format.fixed(l(a, 0), i(a, 1), b(a, 2)));
        r.add("numtext.format.negative", "long enum", "string", a -> Format.negative(l(a, 0), i(a, 1)));
        r.add("numtext.format.man_oku", "long enum", "string", a -> Format.manOku(l(a, 0), i(a, 1)));
        r.add("numtext.format.to_unit", "long enum int enum", "long",
                a -> Format.toUnit(l(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("numtext.format.from_unit", "long int enum enum", "long",
                a -> Format.fromUnit(l(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("numtext.fixed.rescale", "long int int enum", "long",
                a -> Fixed.rescale(l(a, 0), i(a, 1), i(a, 2), i(a, 3)));
    }
}
