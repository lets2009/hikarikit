import XCTest
@testable import HikariKit

private func check(_ ng: inout [String], _ expect: String, _ got: String, _ label: String) {
    if expect != got { ng.append("\(label) 期待=\(expect) 結果=\(got)") }
}

private func b(_ v: Bool) -> String { v ? "1" : "0" }

/// 成功なら結果の文字列、HikariKitNumberError なら "!INVALID"
private func runCatching(_ f: () throws -> Any) -> String {
    do { return String(describing: try f()) } catch is HikariKitNumberError { return "!INVALID" } catch { return "\(error)" }
}

private func valid(_ kind: String, _ s: String) -> Bool {
    switch kind {
    case "mynumber": return CheckDigits.isValidMyNumber(s)
    case "corporate": return CheckDigits.isValidCorporateNumber(s)
    case "invoice": return CheckDigits.isValidInvoiceNumber(s)
    case "gtin": return CheckDigits.isValidGtin(s)
    case "luhn": return CheckDigits.isValidLuhn(s)
    default: fatalError(kind)
    }
}

private func checkDigit(_ kind: String, _ body: String) -> String {
    runCatching {
        switch kind {
        case "mynumber": return try CheckDigits.myNumberCheckDigit(body)
        case "corporate": return try CheckDigits.corporateNumberCheckDigit(body)
        case "gtin": return try CheckDigits.gtinCheckDigit(body)
        case "luhn": return try CheckDigits.luhnCheckDigit(body)
        default: fatalError(kind)
        }
    }
}

final class NumberTests: XCTestCase {

    func test番号の検査() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("number_valid.tsv") {
            check(&ng, r[2], b(valid(r[0], r[1])), "\(r[0]) [\(r[1])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test検査用数字の計算() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("number_check.tsv") {
            check(&ng, r[2], checkDigit(r[0], r[1]), "\(r[0]) [\(r[1])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test正規化() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("number_normalize.tsv") {
            check(&ng, r[1], CheckDigits.normalize(r[0]), "[\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test電話番号() throws {
        var ng: [String] = []
        var n = 0
        for r in try Vectors.tsv("number_phone.tsv") {
            check(&ng, r[1], runCatching { try PhoneNumbers.formatPhone(r[0]) }, "[\(r[0])]")
            if PhoneNumbers.isValidPhone(r[0]) == r[1].hasPrefix("!") { ng.append("isValidPhone [\(r[0])]") }
            n += 1
        }
        XCTAssertTrue(n > 400)
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test郵便番号() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("number_postal.tsv") {
            check(&ng, r[1], runCatching { try PhoneNumbers.formatPostalCode(r[0]) }, "[\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testNilは偽() {
        XCTAssertFalse(CheckDigits.isValidMyNumber(nil) || CheckDigits.isValidCorporateNumber(nil)
            || CheckDigits.isValidInvoiceNumber(nil) || CheckDigits.isValidGtin(nil) || CheckDigits.isValidLuhn(nil))
        XCTAssertFalse(PhoneNumbers.isValidPhone(nil))
        XCTAssertTrue(CheckDigits.isValidInvoiceNumber(CheckDigits.normalize("Ｔ７０００－０１２０－５０００２")))
    }

    func test地方公共団体コード() throws {
        var ng: [String] = []
        var n = 0
        for r in try Vectors.tsv("code_lg.tsv") {
            check(&ng, r[1], b(PublicCodes.isValidLocalGovernmentCode(r[0])), "lg [\(r[0])]")
            n += 1
        }
        for r in try Vectors.tsv("code_lg_check.tsv") {
            check(&ng, r[1], runCatching { try PublicCodes.localGovernmentCodeCheckDigit(r[0]) }, "lg cd [\(r[0])]")
        }
        XCTAssertTrue(n > 1900)
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test学校コード() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("code_school.tsv") {
            check(&ng, r[1], b(PublicCodes.isValidSchoolCode(r[0])), "school strict [\(r[0])]")
            check(&ng, r[2], b(PublicCodes.isValidSchoolCode(r[0], lenient: true)), "school lenient [\(r[0])]")
        }
        for r in try Vectors.tsv("code_school_check.tsv") {
            check(&ng, r[1], runCatching { try PublicCodes.schoolCodeCheckDigit(r[0]) }, "school cd [\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test保険者番号と都道府県() throws {
        var ng: [String] = []
        for r in try Vectors.tsv("code_insurer.tsv") {
            check(&ng, r[1], b(PublicCodes.isValidInsurerNumber(r[0])), "insurer [\(r[0])]")
        }
        for r in try Vectors.tsv("code_prefecture.tsv") {
            check(&ng, r[1], PublicCodes.prefectureName(r[0]) ?? "!INVALID", "pref [\(r[0])]")
        }
        check(&ng, "!INVALID", runCatching { try PublicCodes.insurerNumberCheckDigit("011300") }, "insurer cd 6")
        check(&ng, "2", runCatching { try PublicCodes.insurerNumberCheckDigit("0113001") }, "insurer cd")
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }
}
