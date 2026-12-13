#if HAS_NUMTEXT
import HikariKit

// Numtext の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func numtextFunctions() -> [String: Entry] {
    return [
        "numtext.parse.amount": entryX("string enum", "long") { a in .int(try NumtextParse.amount(a.s(0), a.i(1))) },
        "numtext.parse.fixed": entryX("string int enum", "long") { a in .int(try NumtextParse.fixed(a.s(0), a.i(1), a.i(2))) },
        "numtext.kanji.parse": entryX("string", "long") { a in .int(try NumtextKanji.parse(a.s(0))) },
        "numtext.kanji.to_positional": entryX("long", "string") { a in .string(try NumtextKanji.toPositional(a.i(0))) },
        "numtext.format.fixed": entryX("long int bool", "string") { a in .string(try NumtextFormat.fixed(a.i(0), a.i(1), a.b(2))) },
        "numtext.format.negative": entryX("long enum", "string") { a in .string(try NumtextFormat.negative(a.i(0), a.i(1))) },
        "numtext.format.man_oku": entryX("long enum", "string") { a in .string(try NumtextFormat.manOku(a.i(0), a.i(1))) },
        "numtext.format.to_unit": entryX("long enum int enum", "long") { a in .int(try NumtextFormat.toUnit(a.i(0), a.i(1), a.i(2), a.i(3))) },
        "numtext.format.from_unit": entryX("long int enum enum", "long") { a in .int(try NumtextFormat.fromUnit(a.i(0), a.i(1), a.i(2), a.i(3))) },
        "numtext.fixed.rescale": entryX("long int int enum", "long") { a in .int(try NumtextFixed.rescale(a.i(0), a.i(1), a.i(2), a.i(3))) },
    ]
}
#endif
