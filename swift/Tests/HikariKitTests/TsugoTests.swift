import XCTest
@testable import HikariKit

/// 実行役の table の書き方（行 ; 列 |、セルの中は \; \| \\）を表にする
private func parseTable(_ s: String) -> [[String]] {
    if s.isEmpty { return [] }
    var rows: [[String]] = []
    var row: [String] = []
    var cur = String.UnicodeScalarView()
    let u = Array(s.unicodeScalars)
    var i = 0
    while i < u.count {
        let c = u[i]
        if c == "\\" && i + 1 < u.count && (u[i + 1] == ";" || u[i + 1] == "|" || u[i + 1] == "\\") {
            cur.append(u[i + 1])
            i += 2
            continue
        }
        if c == "|" {
            row.append(String(cur))
            cur = String.UnicodeScalarView()
        } else if c == ";" {
            row.append(String(cur))
            rows.append(row)
            row = []
            cur = String.UnicodeScalarView()
        } else {
            cur.append(c)
        }
        i += 1
    }
    row.append(String(cur))
    rows.append(row)
    return rows
}

private func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

private func runCatching(_ f: () throws -> String) -> String {
    do { return try f() } catch is HikariKitTsugoError { return "!INVALID" } catch { return "\(error)" }
}

final class TsugoTests: XCTestCase {

    func test突き合わせ() throws {
        var ng: [String] = []
        let rows = try Vectors.tsv("tsugo_reconcile.tsv")
        for r in rows {
            let got = runCatching {
                try Match.reconcile(parseTable(r[0]), parseTable(r[1]), r[2]).map { $0.toList.joined(separator: "|") }.joined(separator: ";")
            }
            if !same(r[3], got) { ng.append("spec=\(r[2]) 期待=[\(r[3])] 結果=[\(got)]") }
        }
        XCTAssertGreaterThan(rows.count, 50)
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(10).joined(separator: "\n"))
    }

    func test数える() throws {
        var ng: [String] = []
        let rows = try Vectors.tsv("tsugo_summary.tsv")
        for r in rows {
            let got = runCatching {
                try Match.summary(parseTable(r[0]).map { MatchRow(status: $0[0], leftIndex: 0, rightIndex: 0, columns: "") })
            }
            if !same(r[1], got) { ng.append("[\(r[0])] 期待=[\(r[1])] 結果=[\(got)]") }
        }
        XCTAssertFalse(rows.isEmpty)
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(10).joined(separator: "\n"))
    }

    func test合算の組み合わせ() throws {
        var ng: [String] = []
        let rows = try Vectors.tsv("tsugo_find.tsv")
        for r in rows {
            let got = runCatching {
                let amounts = r[0].isEmpty ? [] : r[0].split(separator: "|", omittingEmptySubsequences: false).map { Int($0)! }
                return try Combination.find(amounts, Int(r[1])!, r[2]).map { String($0) }.joined(separator: "|")
            }
            if !same(r[3], got) { ng.append("[\(r[0])] target=\(r[1]) spec=\(r[2]) 期待=[\(r[3])] 結果=[\(got)]") }
        }
        XCTAssertFalse(rows.isEmpty)
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(10).joined(separator: "\n"))
    }
}
