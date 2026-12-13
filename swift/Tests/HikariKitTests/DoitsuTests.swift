import XCTest
@testable import HikariKit

/// 表の書き方（行 ; 列 |、セルの中は \; \| \\）を表にする。空文字は空の表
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

/// 1 件（| 区切りの list）
private func parseList(_ s: String) -> [String] { s.isEmpty ? [] : parseTable(s)[0] }

private func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

private func runCatching(_ f: () throws -> String) -> String {
    do { return try f() } catch is HikariKitDoitsuError { return "!INVALID" } catch { return "\(error)" }
}

final class DoitsuTests: XCTestCase {

    private func check(_ file: String, _ minRows: Int, _ body: ([String]) -> String) throws {
        var ng: [String] = []
        let rows = try Vectors.tsv(file)
        for r in rows {
            let got = body(r)
            if !same(r[r.count - 1], got) { ng.append("\(r[r.count - 2])\n  期待=[\(r[r.count - 1])]\n  結果=[\(got)]") }
        }
        XCTAssertGreaterThan(rows.count, minRows)
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(10).joined(separator: "\n"))
    }

    func test2件の点数() throws {
        try check("doitsu_score_pair.tsv", 100) { r in
            runCatching { try Score.pair(parseList(r[0]), parseList(r[1]), r[2]).text }
        }
    }

    func test束ね() throws {
        try check("doitsu_cluster_group.tsv", 50) { r in
            runCatching {
                try Cluster.group(parseTable(r[0]), r[1]).map { $0.toList.joined(separator: "|") }.joined(separator: ";")
            }
        }
    }

    func test組の一覧() throws {
        try check("doitsu_cluster_pairs.tsv", 50) { r in
            runCatching {
                try Cluster.pairs(parseTable(r[0]), r[1]).map { $0.toList.joined(separator: "|") }.joined(separator: ";")
            }
        }
    }
}
