#if HAS_ALLOCATE
import HikariKit

// Allocate の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func allocateFunctions() -> [String: Entry] {
    return [
        "allocate.split.by_ratio": entryX("long list:long enum", "list:long") { a in .list((try Split.byRatio(a.i(0), a.li(1), a.i(2))).map { .int($0) }) },
        "allocate.split.equal": entryX("long int enum", "list:long") { a in .list((try Split.equal(a.i(0), a.i(1), a.i(2))).map { .int($0) }) },
        "allocate.split.discount": entryX("list:long long enum", "list:long") { a in .list((try Split.discount(a.li(0), a.i(1), a.i(2))).map { .int($0) }) },
        "allocate.split.tax_to_lines": entryX("list:long int enum enum", "table") { a in .table(try Split.taxToLines(a.li(0), a.i(1), a.i(2), a.i(3))) },
        "allocate.price.line_total": entryX("string string enum", "long") { a in .int(try AllocatePrice.lineTotal(a.s(0), a.s(1), a.i(2))) },
        "allocate.price.apply_rate": entryX("long string enum", "long") { a in .int(try AllocatePrice.applyRate(a.i(0), a.s(1), a.i(2))) },
        "allocate.price.discount": entryX("long enum string enum", "long") { a in .int(try AllocatePrice.discount(a.i(0), a.i(1), a.s(2), a.i(3))) },
        "allocate.price.margin_to_markup": entryX("string int enum", "string") { a in .string(try AllocatePrice.marginToMarkup(a.s(0), a.i(1), a.i(2))) },
        "allocate.price.markup_to_margin": entryX("string int enum", "string") { a in .string(try AllocatePrice.markupToMargin(a.s(0), a.i(1), a.i(2))) },
        "allocate.price.price_from_cost": entryX("long enum string enum", "long") { a in .int(try AllocatePrice.priceFromCost(a.i(0), a.i(1), a.s(2), a.i(3))) },
        "allocate.average.weighted": entryX("list:string list:string int enum", "string") { a in .string(try AllocateAverage.weighted(a.ls(0), a.ls(1), a.i(2), a.i(3))) },
        "allocate.average.moving": entryX("table int enum", "table") { a in .table(try AllocateAverage.moving(a.t(0), a.i(1), a.i(2))) },
        "allocate.average.total": entryX("table string int enum", "list:string") { a in .list((try AllocateAverage.total(a.t(0), a.s(1), a.i(2), a.i(3))).map { .string($0) }) },
    ]
}
#endif
