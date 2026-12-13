#if HAS_DECIMALFORMAT
import HikariKit

// DecimalFormat の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func decimalFormatFunctions() -> [String: Entry] {
    return [
        "decimal_format.packed.encode": entryX("long int bool enum enum", "bytes") { a in .bytes(try DecimalFormatPacked.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4))) },
        "decimal_format.packed.decode": entryX("bytes enum bool", "long") { a in .int(try DecimalFormatPacked.decode(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.packed.is_valid": entryX("bytes enum bool", "bool") { a in .bool(try DecimalFormatPacked.isValid(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.zoned.encode": entryX("long int bool enum enum enum", "bytes") { a in .bytes(try DecimalFormatZoned.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))) },
        "decimal_format.zoned.decode": entryX("bytes enum bool", "long") { a in .int(try DecimalFormatZoned.decode(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.zoned.is_valid": entryX("bytes enum bool", "bool") { a in .bool(try DecimalFormatZoned.isValid(a.by(0), a.i(1), a.b(2))) },
        "decimal_format.binary.size": entryX("int enum", "int") { a in .int(try DecimalFormatBinary.size(a.i(0), a.i(1))) },
        "decimal_format.binary.encode": entryX("long int bool enum enum enum", "bytes") { a in .bytes(try DecimalFormatBinary.encode(a.i(0), a.i(1), a.b(2), a.i(3), a.i(4), a.i(5))) },
        "decimal_format.binary.decode": entryX("bytes int bool enum enum bool", "long") { a in .int(try DecimalFormatBinary.decode(a.by(0), a.i(1), a.b(2), a.i(3), a.i(4), a.b(5))) },
    ]
}
#endif
