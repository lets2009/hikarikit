import XCTest
@testable import HikariKit

private func runCatching(_ f: () throws -> String) -> String {
    do { return try f() } catch let e as HikariKitTextError { return "!INVALID@\(e.index)" } catch { return "\(error)" }
}

private func check(_ ng: inout [String], _ expect: String, _ got: String, _ label: String) {
    if expect != got { ng.append("\(label)\n  期待=[\(expect)]\n  結果=[\(got)]") }
}

private func hex(_ b: [UInt8]) -> String {
    b.map { String(format: "%02X", $0) }.joined()
}

final class TextTests: XCTestCase {

    func test全角から半角() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_hankaku.tsv") {
            check(&ng, r[2], Kana.toHankaku(r[0], flags: Int(r[1])!), "hankaku [\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test半角から全角() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_zenkaku.tsv") {
            check(&ng, r[2], Kana.toZenkaku(r[0], flags: Int(r[1])!), "zenkaku [\(r[0])] flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testひらがなとカタカナ() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_kana.tsv") {
            check(&ng, r[1], Kana.hiraganaToKatakana(r[0]), "hira→kata [\(r[0])]")
            check(&ng, r[2], Kana.katakanaToHiragana(r[0]), "kata→hira [\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test全銀カナ() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_zengin.tsv") {
            let ext = r[1] == "1"
            check(&ng, r[2], runCatching { try Zengin.toZengin(r[0], ext: ext) }, "zengin [\(r[0])] ext=\(r[1])")
            check(&ng, r[3], runCatching { hex(try Zengin.toZenginBytes(r[0], ext: ext)) }, "zenginBytes [\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test口座名義の略語() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_zengin_name.tsv") {
            let ext = r[1] == "1"
            check(&ng, r[2], runCatching { try Zengin.accountName(r[0], ext: ext) }, "accountName [\(r[0])] ext=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testCP932() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("text_cp932.tsv") {
            check(&ng, r[1], String(Cp932.findNonCp932(r[0])), "find [\(r[0])]")
            check(&ng, r[2], Cp932.toCp932Safe(r[0]), "safe [\(r[0])]")
            check(&ng, r[3], String(Cp932.findNonCp932(Cp932.toCp932Safe(r[0]))), "safe→find [\(r[0])]")
            check(&ng, String(r[1] == "-1"), String(Cp932.isCp932(r[0])), "is [\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testその他() throws {
        // タブは TSV に書けないのでここで
        XCTAssertThrowsError(try Zengin.toZengin("ﾔﾏﾀﾞ \tﾀﾛｳ")) {
            XCTAssertEqual(($0 as? HikariKitTextError)?.index, 5)
        }
        // サロゲートペアを壊さない・位置はコードポイントで数える
        XCTAssertEqual(Kana.toHankaku("𠮷ＡＢＣ"), "𠮷ABC")
        XCTAssertThrowsError(try Zengin.toZengin("ヤマ𠮷")) {
            XCTAssertEqual(($0 as? HikariKitTextError)?.index, 2)
        }
        XCTAssertEqual(Cp932.findNonCp932("あい𠮷う"), 2)
        // 略語表
        XCTAssertEqual(Zengin.findAbbreviation("株式会社")?.kana, "ｶ")
        XCTAssertEqual(Zengin.findAbbreviation("生命保険")?.category, .business)
        XCTAssertNil(Zengin.findAbbreviation("株式"))
        XCTAssertEqual(Zengin.abbreviations().count, 64)
        // 全銀の結果は必ず 1 バイト文字（0x20〜0x7E か 0xA1〜0xDF）
        for x in try Zengin.toZenginBytes("ヤマダ￥タロウ", ext: true) {
            XCTAssertTrue((x >= 0x20 && x <= 0x7E) || (x >= 0xA1 && x <= 0xDF))
        }
        XCTAssertEqual(Kana.toZenkaku(""), "")
        // 結合文字が付いた入力でも、スカラー単位で処理する（Character 単位にしない）
        XCTAssertEqual(Cp932.findNonCp932("A\u{3099}"), 1)
    }
}
