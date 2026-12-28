#if HAS_MONEY
import HikariKit

func moneyErrorCode(_ e: Error) -> (String, String)? {
    if e is HikariKitMoneyError { return ("!INVALID", "\(e)") }
    return nil
}

func moneyFunctions() -> [String: Entry] {
    func tax3(_ f: @escaping (Int, Int, Rounding) throws -> Int) -> Entry {
        entry("long int enum", "long") { a in .int(try f(try a.int(0), try a.int(1), try Rounding(code: try a.int(2)))) }
    }
    return [
        "money.tax.round": entry("long long enum", "long") { a in
            .int(try ConsumptionTax.round(try a.int(0), try a.int(1), try Rounding(code: try a.int(2))))
        },
        "money.tax.tax_of_net": tax3(ConsumptionTax.taxOfNet),
        "money.tax.gross_of_net": tax3(ConsumptionTax.grossOfNet),
        "money.tax.tax_in_gross": tax3(ConsumptionTax.taxInGross),
        "money.tax.net_of_gross": tax3(ConsumptionTax.netOfGross),
        "money.tax.invoice": entry("table bool enum", "table") { a in
            let mode = try Rounding(code: try a.int(2))   // 列挙の番号が先（docs/boundary-rules.md の 4）
            // 表の欄の整数: 引数の long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID
            func cell(_ v: String) throws -> Int {
                do { return try parseInt(v) } catch is ProtocolError {
                    throw RunnerError("!INVALID", "[\(MoneyErrorCodes.cellNotInteger)] 税率・金額が整数ではありません: \(v)")
                }
            }
            var lines: [ConsumptionTax.Line] = []
            for r in try a.table(0) {   // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
                guard r.count == 2 else { throw ProtocolError("行は 税率|金額 の 2 列です") }
                lines.append(ConsumptionTax.Line(rate: try cell(r[0]), amount: try cell(r[1])))
            }
            let totals = try ConsumptionTax.invoice(lines, inclusive: try a.bool(1), mode)
            return .table(totals.map { [String($0.rate), String($0.net), String($0.tax), String($0.gross)] })
        },
        "money.kanji_numbers.to_kanji": entry("long", "string") { a in .string(try KanjiNumbers.toKanji(try a.int(0))) },
        "money.kanji_numbers.to_daiji": entry("long", "string") { a in .string(try KanjiNumbers.toDaiji(try a.int(0))) },
        "money.kanji_numbers.receipt_amount": entry("long", "string") { a in .string(try KanjiNumbers.receiptAmount(try a.int(0))) },
        "money.kanji_numbers.with_commas": entry("long", "string") { a in .string(try KanjiNumbers.withCommas(try a.int(0))) },
    ]
}
#endif
