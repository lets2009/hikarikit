import XCTest
@testable import HikariKit

/// 文字列は Unicode スカラーの並びで比べる（Swift の String の == は正規化の違いを同一視するため）
private func same(_ a: String, _ b: String) -> Bool {
    a.unicodeScalars.elementsEqual(b.unicodeScalars)
}

private func check(_ ng: inout [String], _ expect: String, _ got: String, _ label: String) {
    if !same(expect, got) { ng.append("\(label) 期待=[\(expect)] 結果=[\(got)]") }
}

/// 成功なら結果の文字列、HikariKitNayoseError なら "!INVALID"
private func runCatching(_ f: () throws -> String) -> String {
    do { return try f() } catch is HikariKitNayoseError { return "!INVALID" } catch { return "\(error)" }
}

final class NayoseTests: XCTestCase {

    private func textRows(_ file: String) throws {
        var ng: [String] = []
        for r in try Vectors.tsv(file) {
            let got = runCatching { try Nayose.normalizeText(r[0], flags: Int(r[1])!) }
            check(&ng, r[2], got, "[\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test汎用のそろえ() throws { try textRows("nayose_text.tsv") }

    func test幅互換の表の全件() throws { try textRows("nayose_text_table.tsv") }

    func test旧字体の表の全件() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_kanji.tsv") {
            check(&ng, r[1], Nayose.standardKanji(r[0]), "[\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test会社名() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_company.tsv") {
            let got = runCatching { try Nayose.normalizeCompany(r[0], flags: Int(r[1])!, corpMode: Int(r[2])!) }
            check(&ng, r[3], got, "[\(r[0])] flags=\(r[1]) mode=\(r[2])")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test法人格の分解() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_company_parts.tsv") {
            let p = Nayose.companyParts(r[0])
            if p.type != Int(r[1])! || p.position != Int(r[2])! || !same(p.body, r[3]) {
                ng.append("[\(r[0])] 期待=\(r[1]),\(r[2]),[\(r[3])] 結果=\(p.type),\(p.position),[\(p.body)]")
            }
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test氏名() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_person.tsv") {
            check(&ng, r[2], runCatching { try Nayose.normalizePerson(r[0], flags: Int(r[1])!) }, "[\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test読みのカナ() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_kana.tsv") {
            check(&ng, r[2], runCatching { try Nayose.normalizeKana(r[0], flags: Int(r[1])!) }, "[\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test住所() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("nayose_address.tsv") {
            check(&ng, r[2], runCatching { try Nayose.normalizeAddress(r[0], flags: Int(r[1])!) }, "[\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, "\(ng.count) 件\n" + ng.prefix(30).joined(separator: "\n"))
    }

    func test範囲外はエラー() {
        XCTAssertThrowsError(try Nayose.normalizeText("a", flags: 256))
        XCTAssertThrowsError(try Nayose.normalizeCompany("a", flags: 0, corpMode: 3))
        XCTAssertEqual(try Nayose.normalizeText("", flags: 255), "")
    }
}
