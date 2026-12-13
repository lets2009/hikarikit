import XCTest
@testable import HikariKit

private func outcome(_ f: () throws -> Any) -> String {
    do { return "\(try f())" } catch is HikariKitMoneyError { return "!INVALID" } catch { return "\(error)" }
}

private func check(_ ng: inout [String], _ expect: String, _ got: String, _ label: String) {
    if expect != got { ng.append("\(label) 期待=\(expect) 結果=\(got)") }
}

final class MoneyTests: XCTestCase {

    func test端数処理() throws {
        var ng: [String] = []
        var n = 0
        for r in try Vectors.tsv("money_round.tsv") {
            for m in 0..<4 {
                let mode = try Rounding(code: m)
                check(&ng, r[2 + m], outcome { try ConsumptionTax.round(Int(r[0])!, Int(r[1])!, mode) }, "round \(r[0])/\(r[1]) \(mode)")
                n += 1
            }
        }
        XCTAssertTrue(n >= 100)
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test外税() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("money_tax.tsv") {
            for m in 0..<4 {
                let mode = try Rounding(code: m)
                let net = Int(r[0])!
                let rate = Int(r[1])!
                check(&ng, r[2 + m], outcome { try ConsumptionTax.taxOfNet(net, rate, mode) }, "tax \(net) \(rate)% \(mode)")
                if !r[2 + m].hasPrefix("!") {
                    check(&ng, String(net + Int(r[2 + m])!), outcome { try ConsumptionTax.grossOfNet(net, rate, mode) }, "gross \(net)")
                }
            }
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test内税() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("money_tax_included.tsv") {
            for m in 0..<4 {
                let mode = try Rounding(code: m)
                let gross = Int(r[0])!
                let rate = Int(r[1])!
                check(&ng, r[2 + m], outcome { try ConsumptionTax.taxInGross(gross, rate, mode) }, "taxIn \(gross) \(rate)% \(mode)")
                if !r[2 + m].hasPrefix("!") {
                    check(&ng, String(gross - Int(r[2 + m])!), outcome { try ConsumptionTax.netOfGross(gross, rate, mode) }, "net \(gross)")
                }
            }
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testインボイス() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("money_invoice.tsv") {
            var lines: [ConsumptionTax.Line] = []
            for p in r[0].split(separator: ";") {
                let x = p.split(separator: ":")
                lines.append(ConsumptionTax.Line(rate: Int(x[0])!, amount: Int(x[1])!))
            }
            let inclusive = r[1] == "1"
            let mode = try Rounding(code: Int(r[2])!)
            check(&ng, r[3], outcome {
                try ConsumptionTax.invoice(lines, inclusive: inclusive, mode)
                    .map { "\($0.rate):\($0.net):\($0.tax):\($0.gross)" }.joined(separator: ";")
            }, "invoice [\(r[0])] inclusive=\(r[1]) mode=\(r[2])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test漢数字と大字() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("money_kanji.tsv") {
            let n = Int(r[0])!
            check(&ng, r[1], outcome { try KanjiNumbers.toKanji(n) }, "kanji \(n)")
            check(&ng, r[2], outcome { try KanjiNumbers.toDaiji(n) }, "daiji \(n)")
            check(&ng, r[3], outcome { try KanjiNumbers.receiptAmount(n) }, "receipt \(n)")
        }
        for r in try Vectors.tsv("money_commas.tsv") {
            check(&ng, r[1], outcome { try KanjiNumbers.withCommas(Int(r[0])!) }, "commas \(r[0])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testその他() throws {
        XCTAssertThrowsError(try Rounding(code: 4))
        XCTAssertThrowsError(try ConsumptionTax.round(1, 0, .down))
        XCTAssertEqual(try ConsumptionTax.round(-3, 2, .halfUp), -2)
        // 端数処理の境目: 大きな数でも桁あふれしない
        XCTAssertEqual(try ConsumptionTax.round(Int.max, 2, .halfUp), Int.max / 2 + 1)
        XCTAssertThrowsError(try ConsumptionTax.round(Int.min, 2, .down))
    }
}
