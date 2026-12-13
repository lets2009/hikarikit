import XCTest
@testable import HikariKit

// 正解表（encoding_cp932.tsv, encoding_custom.tsv, encoding_ebcdic.tsv, encoding_utf.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Encoding.swift と同じ表（生成）。
final class EncodingTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waEncodingFunctions(), ["encoding_cp932.tsv", "encoding_custom.tsv", "encoding_ebcdic.tsv", "encoding_utf.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Encoding の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waEncodingFunctions() -> [String: WAEntry] {
    return [
        "encoding.convert.apply_replace_table": waEntryX("string string", "string") { a in .string(try EncodingConvert.applyReplaceTable(a.s(0), a.s(1))) },
        "encoding.utf8.encode": waEntryX("string", "bytes") { a in .bytes(try EncodingUtf8.encode(a.s(0))) },
        "encoding.utf8.decode": waEntryX("bytes", "string") { a in .string(try EncodingUtf8.decode(a.by(0))) },
        "encoding.utf8.is_valid": waEntryX("bytes", "bool") { a in .bool(try EncodingUtf8.isValid(a.by(0))) },
        "encoding.utf16.encode": waEntryX("string enum bool", "bytes") { a in .bytes(try EncodingUtf16.encode(a.s(0), a.i(1), a.b(2))) },
        "encoding.utf16.decode": waEntryX("bytes enum", "string") { a in .string(try EncodingUtf16.decode(a.by(0), a.i(1))) },
        "encoding.bom.detect": waEntryX("bytes", "string") { a in .string(try EncodingBom.detect(a.by(0))) },
        "encoding.bom.strip": waEntryX("bytes", "bytes") { a in .bytes(try EncodingBom.strip(a.by(0))) },
        "encoding.cp932.encode": waEntryX("string enum string", "bytes") { a in .bytes(try EncodingCp932.encode(a.s(0), a.i(1), a.s(2))) },
        "encoding.cp932.find_unconvertible": waEntryX("string string", "long") { a in .int(try EncodingCp932.findUnconvertible(a.s(0), a.s(1))) },
        "encoding.cp932.decode": waEntryX("bytes enum", "string") { a in .string(try EncodingCp932.decode(a.by(0), a.i(1))) },
        "encoding.ebcdic.encode": waEntryX("string enum enum", "bytes") { a in .bytes(try EncodingEbcdic.encode(a.s(0), a.i(1), a.i(2))) },
        "encoding.ebcdic.decode": waEntryX("bytes enum enum", "string") { a in .string(try EncodingEbcdic.decode(a.by(0), a.i(1), a.i(2))) },
        "encoding.ebcdic.find_unconvertible": waEntryX("string enum", "long") { a in .int(try EncodingEbcdic.findUnconvertible(a.s(0), a.i(1))) },
        "encoding.ebcdic.is_valid": waEntryX("bytes enum", "bool") { a in .bool(try EncodingEbcdic.isValid(a.by(0), a.i(1))) },
        "encoding.custom.check_table": waEntryX("string", "long") { a in .int(try EncodingCustom.checkTable(a.s(0))) },
        "encoding.custom.encode": waEntryX("string string enum", "bytes") { a in .bytes(try EncodingCustom.encode(a.s(0), a.s(1), a.i(2))) },
        "encoding.custom.decode": waEntryX("bytes string enum", "string") { a in .string(try EncodingCustom.decode(a.by(0), a.s(1), a.i(2))) },
    ]
}
