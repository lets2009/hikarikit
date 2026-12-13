#if HAS_ENCODING
import HikariKit

// Encoding の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func encodingFunctions() -> [String: Entry] {
    return [
        "encoding.convert.apply_replace_table": entryX("string string", "string") { a in .string(try EncodingConvert.applyReplaceTable(a.s(0), a.s(1))) },
        "encoding.utf8.encode": entryX("string", "bytes") { a in .bytes(try EncodingUtf8.encode(a.s(0))) },
        "encoding.utf8.decode": entryX("bytes", "string") { a in .string(try EncodingUtf8.decode(a.by(0))) },
        "encoding.utf8.is_valid": entryX("bytes", "bool") { a in .bool(try EncodingUtf8.isValid(a.by(0))) },
        "encoding.utf16.encode": entryX("string enum bool", "bytes") { a in .bytes(try EncodingUtf16.encode(a.s(0), a.i(1), a.b(2))) },
        "encoding.utf16.decode": entryX("bytes enum", "string") { a in .string(try EncodingUtf16.decode(a.by(0), a.i(1))) },
        "encoding.bom.detect": entryX("bytes", "string") { a in .string(try EncodingBom.detect(a.by(0))) },
        "encoding.bom.strip": entryX("bytes", "bytes") { a in .bytes(try EncodingBom.strip(a.by(0))) },
        "encoding.cp932.encode": entryX("string enum string", "bytes") { a in .bytes(try EncodingCp932.encode(a.s(0), a.i(1), a.s(2))) },
        "encoding.cp932.find_unconvertible": entryX("string string", "long") { a in .int(try EncodingCp932.findUnconvertible(a.s(0), a.s(1))) },
        "encoding.cp932.decode": entryX("bytes enum", "string") { a in .string(try EncodingCp932.decode(a.by(0), a.i(1))) },
        "encoding.ebcdic.encode": entryX("string enum enum", "bytes") { a in .bytes(try EncodingEbcdic.encode(a.s(0), a.i(1), a.i(2))) },
        "encoding.ebcdic.decode": entryX("bytes enum enum", "string") { a in .string(try EncodingEbcdic.decode(a.by(0), a.i(1), a.i(2))) },
        "encoding.ebcdic.find_unconvertible": entryX("string enum", "long") { a in .int(try EncodingEbcdic.findUnconvertible(a.s(0), a.i(1))) },
        "encoding.ebcdic.is_valid": entryX("bytes enum", "bool") { a in .bool(try EncodingEbcdic.isValid(a.by(0), a.i(1))) },
        "encoding.custom.check_table": entryX("string", "long") { a in .int(try EncodingCustom.checkTable(a.s(0))) },
        "encoding.custom.encode": entryX("string string enum", "bytes") { a in .bytes(try EncodingCustom.encode(a.s(0), a.s(1), a.i(2))) },
        "encoding.custom.decode": entryX("bytes string enum", "string") { a in .string(try EncodingCustom.decode(a.by(0), a.s(1), a.i(2))) },
    ]
}
#endif
