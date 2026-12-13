import XCTest
@testable import HikariKit

// 正解表（fixed_pad.tsv, fixed_record.tsv, fixed_width.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Fixed.swift と同じ表（生成）。
final class FixedTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waFixedFunctions(), ["fixed_pad.tsv", "fixed_record.tsv", "fixed_width.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Fixed の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waFixedFunctions() -> [String: WAEntry] {
    return [
        "fixed.width.byte_length": waEntryX("string enum", "long") { a in .int(try FixedWidth.byteLength(a.s(0), a.i(1))) },
        "fixed.width.fits": waEntryX("string long enum", "bool") { a in .bool(try FixedWidth.fits(a.s(0), a.i(1), a.i(2))) },
        "fixed.width.truncate": waEntryX("string long enum", "string") { a in .string(try FixedWidth.truncate(a.s(0), a.i(1), a.i(2))) },
        "fixed.pad.ljust": waEntryX("string long string enum enum", "string") { a in .string(try FixedPad.ljust(a.s(0), a.i(1), a.s(2), a.i(3), a.i(4))) },
        "fixed.pad.rjust": waEntryX("string long string enum enum", "string") { a in .string(try FixedPad.rjust(a.s(0), a.i(1), a.s(2), a.i(3), a.i(4))) },
        "fixed.pad.zero_pad": waEntryX("long long enum", "string") { a in .string(try FixedPad.zeroPad(a.i(0), a.i(1), a.i(2))) },
        "fixed.record.record_length": waEntryX("string", "long") { a in .int(try FixedRecord.recordLength(a.s(0))) },
        "fixed.record.split": waEntryX("string string", "table") { a in .table(try FixedRecord.split(a.s(0), a.s(1))) },
        "fixed.record.split_hex": waEntryX("bytes string", "table") { a in .table(try FixedRecord.splitHex(a.by(0), a.s(1))) },
        "fixed.record.join_hex": waEntryX("string table", "bytes") { a in .bytes(try FixedRecord.joinHex(a.s(0), a.t(1))) },
        "fixed.record.join": waEntryX("string table", "string") { a in .string(try FixedRecord.join(a.s(0), a.t(1))) },
    ]
}
