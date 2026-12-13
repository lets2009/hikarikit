#if HAS_FIXED
import HikariKit

// Fixed の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func fixedFunctions() -> [String: Entry] {
    return [
        "fixed.width.byte_length": entryX("string enum", "long") { a in .int(try FixedWidth.byteLength(a.s(0), a.i(1))) },
        "fixed.width.fits": entryX("string long enum", "bool") { a in .bool(try FixedWidth.fits(a.s(0), a.i(1), a.i(2))) },
        "fixed.width.truncate": entryX("string long enum", "string") { a in .string(try FixedWidth.truncate(a.s(0), a.i(1), a.i(2))) },
        "fixed.pad.ljust": entryX("string long string enum enum", "string") { a in .string(try FixedPad.ljust(a.s(0), a.i(1), a.s(2), a.i(3), a.i(4))) },
        "fixed.pad.rjust": entryX("string long string enum enum", "string") { a in .string(try FixedPad.rjust(a.s(0), a.i(1), a.s(2), a.i(3), a.i(4))) },
        "fixed.pad.zero_pad": entryX("long long enum", "string") { a in .string(try FixedPad.zeroPad(a.i(0), a.i(1), a.i(2))) },
        "fixed.record.record_length": entryX("string", "long") { a in .int(try FixedRecord.recordLength(a.s(0))) },
        "fixed.record.split": entryX("string string", "table") { a in .table(try FixedRecord.split(a.s(0), a.s(1))) },
        "fixed.record.split_hex": entryX("bytes string", "table") { a in .table(try FixedRecord.splitHex(a.by(0), a.s(1))) },
        "fixed.record.join_hex": entryX("string table", "bytes") { a in .bytes(try FixedRecord.joinHex(a.s(0), a.t(1))) },
        "fixed.record.join": entryX("string table", "string") { a in .string(try FixedRecord.join(a.s(0), a.t(1))) },
    ]
}
#endif
