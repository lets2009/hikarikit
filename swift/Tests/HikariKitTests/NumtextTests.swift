import XCTest
@testable import HikariKit

// 正解表（numtext_format.tsv, numtext_kanji.tsv, numtext_parse.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Numtext.swift と同じ表（生成）。
final class NumtextTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waNumtextFunctions(), ["numtext_format.tsv", "numtext_kanji.tsv", "numtext_parse.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Numtext の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waNumtextFunctions() -> [String: WAEntry] {
    return [
        "numtext.parse.amount": waEntryX("string enum", "long") { a in .int(try NumtextParse.amount(a.s(0), a.i(1))) },
        "numtext.parse.fixed": waEntryX("string int enum", "long") { a in .int(try NumtextParse.fixed(a.s(0), a.i(1), a.i(2))) },
        "numtext.kanji.parse": waEntryX("string", "long") { a in .int(try NumtextKanji.parse(a.s(0))) },
        "numtext.kanji.to_positional": waEntryX("long", "string") { a in .string(try NumtextKanji.toPositional(a.i(0))) },
        "numtext.format.fixed": waEntryX("long int bool", "string") { a in .string(try NumtextFormat.fixed(a.i(0), a.i(1), a.b(2))) },
        "numtext.format.negative": waEntryX("long enum", "string") { a in .string(try NumtextFormat.negative(a.i(0), a.i(1))) },
        "numtext.format.man_oku": waEntryX("long enum", "string") { a in .string(try NumtextFormat.manOku(a.i(0), a.i(1))) },
        "numtext.format.to_unit": waEntryX("long enum int enum", "long") { a in .int(try NumtextFormat.toUnit(a.i(0), a.i(1), a.i(2), a.i(3))) },
        "numtext.format.from_unit": waEntryX("long int enum enum", "long") { a in .int(try NumtextFormat.fromUnit(a.i(0), a.i(1), a.i(2), a.i(3))) },
        "numtext.fixed.rescale": waEntryX("long int int enum", "long") { a in .int(try NumtextFixed.rescale(a.i(0), a.i(1), a.i(2), a.i(3))) },
    ]
}
