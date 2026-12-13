import XCTest
@testable import HikariKit

// 正解表（decimal_format_binary.tsv, decimal_format_packed.tsv, decimal_format_zoned.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/DecimalFormat.swift と同じ表（生成）。
final class DecimalFormatTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waDecimalFormatFunctions(), ["decimal_format_binary.tsv", "decimal_format_packed.tsv", "decimal_format_zoned.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// DecimalFormat の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waDecimalFormatFunctions() -> [String: WAEntry] {
    return [
        "decimal_format.packed.encode": waEntryX("long int bool enum enum", "bytes") { a in .bytes(try DecimalFormatPacked.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4))) },
        "decimal_format.packed.decode": waEntryX("bytes enum bool", "long") { a in .int(try DecimalFormatPacked.decode(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.packed.is_valid": waEntryX("bytes enum bool", "bool") { a in .bool(try DecimalFormatPacked.isValid(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.zoned.encode": waEntryX("long int bool enum enum enum", "bytes") { a in .bytes(try DecimalFormatZoned.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))) },
        "decimal_format.zoned.decode": waEntryX("bytes enum bool", "long") { a in .int(try DecimalFormatZoned.decode(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.zoned.is_valid": waEntryX("bytes enum bool", "bool") { a in .bool(try DecimalFormatZoned.isValid(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.binary.size": waEntryX("int enum", "int") { a in .int(try DecimalFormatBinary.size(a.i(0), a.i(1))) },
        "decimal_format.binary.encode": waEntryX("long int bool enum enum enum", "bytes") { a in .bytes(try DecimalFormatBinary.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))) },
        "decimal_format.binary.decode": waEntryX("bytes int bool enum enum bool", "long") { a in .int(try DecimalFormatBinary.decode(a.by(0), a.i(1), a.b(2), a.i(3), a.i(4), a.b(5))) },
    ]
}
