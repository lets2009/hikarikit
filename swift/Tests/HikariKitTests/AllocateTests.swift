import XCTest
@testable import HikariKit

// 正解表（allocate_average.tsv, allocate_price.tsv, allocate_split.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Allocate.swift と同じ表（生成）。
final class AllocateTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waAllocateFunctions(), ["allocate_average.tsv", "allocate_price.tsv", "allocate_split.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Allocate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waAllocateFunctions() -> [String: WAEntry] {
    return [
        "allocate.split.by_ratio": waEntryX("long list:long enum", "list:long") { a in .list((try Split.byRatio(a.i(0), a.li(1), a.i(2))).map { .int($0) }) },
        "allocate.split.equal": waEntryX("long int enum", "list:long") { a in .list((try Split.equal(a.i(0), a.i(1), a.i(2))).map { .int($0) }) },
        "allocate.split.discount": waEntryX("list:long long enum", "list:long") { a in .list((try Split.discount(a.li(0), a.i(1), a.i(2))).map { .int($0) }) },
        "allocate.split.tax_to_lines": waEntryX("list:long int enum enum", "table") { a in .table(try Split.taxToLines(a.li(0), a.i(1), a.i(2), a.i(3))) },
        "allocate.price.line_total": waEntryX("string string enum", "long") { a in .int(try AllocatePrice.lineTotal(a.s(0), a.s(1), a.i(2))) },
        "allocate.price.apply_rate": waEntryX("long string enum", "long") { a in .int(try AllocatePrice.applyRate(a.i(0), a.s(1), a.i(2))) },
        "allocate.price.discount": waEntryX("long enum string enum", "long") { a in .int(try AllocatePrice.discount(a.i(0), a.i(1), a.s(2), a.i(3))) },
        "allocate.price.margin_to_markup": waEntryX("string int enum", "string") { a in .string(try AllocatePrice.marginToMarkup(a.s(0), a.i(1), a.i(2))) },
        "allocate.price.markup_to_margin": waEntryX("string int enum", "string") { a in .string(try AllocatePrice.markupToMargin(a.s(0), a.i(1), a.i(2))) },
        "allocate.price.price_from_cost": waEntryX("long enum string enum", "long") { a in .int(try AllocatePrice.priceFromCost(a.i(0), a.i(1), a.s(2), a.i(3))) },
        "allocate.average.weighted": waEntryX("list:string list:string int enum", "string") { a in .string(try AllocateAverage.weighted(a.ls(0), a.ls(1), a.i(2), a.i(3))) },
        "allocate.average.moving": waEntryX("table int enum", "table") { a in .table(try AllocateAverage.moving(a.t(0), a.i(1), a.i(2))) },
        "allocate.average.total": waEntryX("table string int enum", "list:string") { a in .list((try AllocateAverage.total(a.t(0), a.s(1), a.i(2), a.i(3))).map { .string($0) }) },
    ]
}
