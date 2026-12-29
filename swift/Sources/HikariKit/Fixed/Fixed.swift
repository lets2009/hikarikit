// 固定長（fixed.*）。幅は CP932 のバイト数（半角 1・全角 2）で数える。

enum FixedCore {
    /// 幅・レコードの長さの上限（バイト）
    static let maxWidth = 100_000
    static let maxFields = 1000

    static func badAt(_ pos: Int) -> BizError { BizError.invalid(at: String(pos), "", errorCode: FixedErrorCodes.charNotInCp932) }

    static func charWidth(_ c: Unicode.Scalar, _ other: Int, _ pos: Int) throws -> Int {
        if let w = EncodingCp932.charWidth(c) { return w }
        if other == 0 { throw badAt(pos) }
        return other
    }

    static func otherOk(_ other: Int) throws {
        if other < 0 || other > 2 { throw BizError.invalid("CP932 に無い文字の扱いが不正です", errorCode: ComErrorCodes.badEnum) }
    }

    static func widthArg(_ width: Int) throws {
        if width < 0 { throw BizError.invalid("幅が負です", errorCode: FixedErrorCodes.badWidth) }
        if width > maxWidth { throw BizError.range("幅が大きすぎます", errorCode: FixedErrorCodes.widthTooLarge) }
    }

    static func bytesLen(_ s: Cps, _ other: Int) throws -> Int {
        var n = 0
        for (i, c) in s.enumerated() { n += try charWidth(c, other, i) }
        return n
    }

    static func truncate(_ s: Cps, _ width: Int, _ other: Int) throws -> Cps {
        var tot = 0
        for (i, c) in s.enumerated() {
            let w = try charWidth(c, other, i)
            if tot + w > width { return Array(s[..<i]) }
            tot += w
        }
        return s
    }
}

public enum FixedWidth {
    public static func byteLength(_ s: String, _ other: Int) throws -> Int { do {
        try FixedCore.otherOk(other)
        return try FixedCore.bytesLen(cps(s), other)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_WIDTH_BYTE_LENGTH, [s, other])
        }
    }

    public static func fits(_ s: String, _ width: Int, _ other: Int) throws -> Bool { do {
        try FixedCore.otherOk(other)
        try FixedCore.widthArg(width)
        return try FixedCore.bytesLen(cps(s), other) <= width
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_WIDTH_FITS, [s, width, other])
        }
    }

    public static func truncate(_ s: String, _ width: Int, _ other: Int) throws -> String { do {
        try FixedCore.otherOk(other)
        try FixedCore.widthArg(width)
        return str(try FixedCore.truncate(cps(s), width, other))
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_WIDTH_TRUNCATE, [s, width, other])
        }
    }
}

public enum FixedPad {
    private static func fillWidth(_ fill: String) throws -> Int {
        let u = cps(fill)
        if u.count != 1 { throw BizError.invalid("埋め文字は 1 文字です", errorCode: FixedErrorCodes.badFillLength) }
        guard let w = EncodingCp932.charWidth(u[0]) else { throw BizError.invalid("埋め文字が CP932 に無い文字です", errorCode: FixedErrorCodes.fillNotInCp932) }
        return w
    }

    private static func pad(_ s: String, _ width: Int, _ fill: String, _ overflow: Int, _ other: Int, _ left: Bool) throws -> String {
        try FixedCore.otherOk(other)
        try FixedCore.widthArg(width)
        if overflow != 0 && overflow != 1 { throw BizError.invalid("あふれたときの扱いが不正です", errorCode: ComErrorCodes.badEnum) }
        let fw = try fillWidth(fill)
        var rs = cps(s)
        var n = try FixedCore.bytesLen(rs, other)
        if n > width {
            if overflow == 0 { throw BizError.range("幅を超えています", errorCode: FixedErrorCodes.valueTooLong) }
            rs = try FixedCore.truncate(rs, width, other)
            n = try FixedCore.bytesLen(rs, other)
        }
        let rem = width - n
        var p: Cps = []
        let f = cps(fill)
        for _ in 0..<(rem / fw) { p.append(contentsOf: f) }
        if rem % fw != 0 { p.append(" ") }
        return left ? str(p + rs) : str(rs + p)
    }

    public static func ljust(_ s: String, _ width: Int, _ fill: String, _ overflow: Int, _ other: Int) throws -> String { do {
        return try pad(s, width, fill, overflow, other, false)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_PAD_LJUST, [s, width, fill, overflow, other])
        }
    }

    public static func rjust(_ s: String, _ width: Int, _ fill: String, _ overflow: Int, _ other: Int) throws -> String { do {
        return try pad(s, width, fill, overflow, other, true)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_PAD_RJUST, [s, width, fill, overflow, other])
        }
    }

    public static func zeroPad(_ n: Int, _ width: Int, _ sign: Int) throws -> String { do {
        try FixedCore.widthArg(width)
        if sign != 0 && sign != 1 { throw BizError.invalid("符号の扱いが不正です", errorCode: ComErrorCodes.badEnum) }
        if width < 1 { throw BizError.invalid("幅は 1 以上です", errorCode: FixedErrorCodes.badWidth) }
        let d = String(n.magnitude)
        let dl = d.utf8.count
        if n < 0 {
            if sign == 0 { throw BizError.invalid("負の数です", errorCode: FixedErrorCodes.negativeNotAllowed) }
            if dl + 1 > width { throw BizError.range("桁があふれます", errorCode: FixedErrorCodes.digitsOverflow) }
            return "-" + String(repeating: "0", count: width - 1 - dl) + d
        }
        if dl > width { throw BizError.range("桁があふれます", errorCode: FixedErrorCodes.digitsOverflow) }
        return String(repeating: "0", count: width - dl) + d
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_PAD_ZERO_PAD, [n, width, sign])
        }
    }
}

public enum FixedRecord {
    private typealias C = FixedCore

    private struct Field {
        var name: String
        var pos: Int
        var ln: Int
        var kind: UInt8
    }

    private static func isName(_ n: Cps) -> Bool {
        func al(_ c: Unicode.Scalar) -> Bool { (c.value >= 0x41 && c.value <= 0x5A) || (c.value >= 0x61 && c.value <= 0x7A) }
        guard let f = n.first, al(f) || f == "_" else { return false }
        return n.allSatisfy { al($0) || ($0.value >= 0x30 && $0.value <= 0x39) || $0 == "_" }
    }

    private static func parseSpec(_ spec: String) throws -> [Field] {
        if spec.isEmpty { throw BizError.invalid(at: "1", "", errorCode: FixedErrorCodes.specEmpty) }
        let items = cps(spec).splitBy(cps(","))
        if items.count > C.maxFields { throw BizError.range("項目が多すぎます", errorCode: FixedErrorCodes.tooManyFields) }
        var out: [Field] = []
        var names = Set<[UInt8]>()
        for (i, it) in items.enumerated() {
            let n = String(i + 1)
            let p = it.splitBy(cps(":"))
            if p.count != 4 || !isName(p[0]) || p[3].count != 1 || !cps("XMC9S").contains(p[3][0]) { throw BizError.invalid(at: n, "", errorCode: FixedErrorCodes.badFieldDefinition) }
            for x in p[1...2] where !x.isAsciiDigits || x.count > 9 { throw BizError.invalid(at: n, "", errorCode: FixedErrorCodes.badFieldDefinition) }
            let pos = p[1].atoi
            let ln = p[2].atoi
            if pos < 1 || ln < 1 { throw BizError.invalid(at: n, "", errorCode: FixedErrorCodes.badFieldDefinition) }
            if pos + ln - 1 > C.maxWidth { throw BizError.range("レコードが長すぎます", errorCode: FixedErrorCodes.recordTooLong) }
            if p[3][0] == "M" && ln % 2 != 0 { throw BizError.invalid(at: n, "", errorCode: FixedErrorCodes.badFieldDefinition) }
            if p[0][0] != "_" {
                let key = Array(str(p[0]).utf8)
                if names.contains(key) { throw BizError.invalid(at: n, "", errorCode: FixedErrorCodes.badFieldDefinition) }
                names.insert(key)
            }
            out.append(Field(name: str(p[0]), pos: pos, ln: ln, kind: UInt8(p[3][0].value)))
        }
        var spans = out.enumerated().map { ($0.element.pos, $0.element.pos + $0.element.ln - 1, $0.offset + 1) }
        spans.sort { $0 < $1 }
        if spans.count >= 2 {
            for k in 0..<(spans.count - 1) {
                let a = spans[k], b = spans[k + 1]
                if b.0 <= a.1 { throw BizError.invalid(at: String(max(a.2, b.2)), "", errorCode: FixedErrorCodes.badFieldDefinition) }
            }
        }
        return out
    }

    private static func recLen(_ fs: [Field]) -> Int { fs.map { $0.pos + $0.ln - 1 }.max() ?? 0 }

    private static func isHidden(_ f: Field) -> Bool { f.name.unicodeScalars.first == "_" }

    private static func decodeField(_ raw: [UInt8], _ kind: UInt8) throws -> String {
        var chars: [(Unicode.Scalar, Int)] = []
        var i = 0
        while i < raw.count {
            let (c, n) = EncodingCp932.decodeAt(raw, i)
            guard let cc = c else { throw BizError.parse("CP932 として読めません", errorCode: FixedErrorCodes.badCp932Bytes) }
            chars.append((cc, n))
            i += n
        }
        func text() -> Cps { chars.map { $0.0 } }
        func rtrim(_ s: Cps, _ ch: Unicode.Scalar) -> Cps {
            var t = s
            while t.last == ch { t.removeLast() }
            return t
        }
        switch kind {
        case 0x58:  // X
            if chars.contains(where: { $0.1 != 1 }) { throw BizError.parse("半角の項目に全角があります", errorCode: FixedErrorCodes.fieldKindMismatch) }
            return str(rtrim(text(), " "))
        case 0x4D:  // M
            if chars.contains(where: { $0.1 != 2 }) { throw BizError.parse("全角の項目に半角があります", errorCode: FixedErrorCodes.fieldKindMismatch) }
            return str(rtrim(text(), "\u{3000}"))
        case 0x43:  // C
            return str(rtrim(text(), " "))
        default: break
        }
        if raw.contains(where: { $0 >= 0x80 }) { throw BizError.parse("数字の項目に半角英数以外があります", errorCode: FixedErrorCodes.notANumber) }
        var t = raw
        if !t.contains(where: { $0 != 0x20 }) { return "" }
        var neg = false
        if kind == 0x53 && (t.first == 0x2D || t.first == 0x2B) {
            neg = t.first == 0x2D
            t.removeFirst()
        }
        if t.isEmpty || !t.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) { throw BizError.parse("数字の項目が数字ではありません", errorCode: FixedErrorCodes.notANumber) }
        var k = 0
        while k < t.count && t[k] == 0x30 { k += 1 }
        var body = Array(t[k...])
        if body.isEmpty { body = [0x30] }
        let s = String(decoding: body, as: UTF8.self)
        if neg && s != "0" { return "-" + s }
        return s
    }

    private static func splitBytes(_ data: [UInt8], _ spec: String) throws -> [[String]] {
        let fs = try parseSpec(spec)
        if data.count != recLen(fs) { throw BizError.parse("レコードの長さが定義と違います", errorCode: FixedErrorCodes.recordLengthMismatch) }
        var out: [[String]] = []
        for f in fs where !isHidden(f) {
            out.append([f.name, try decodeField(Array(data[(f.pos - 1)..<(f.pos - 1 + f.ln)]), f.kind)])
        }
        return out
    }

    private static func lineBytes(_ line: String) throws -> [UInt8] {
        var out: [UInt8] = []
        for (i, c) in line.unicodeScalars.enumerated() {
            guard let b = EncodingCp932.encodeChar(c) else { throw C.badAt(i) }
            out.append(contentsOf: b)
        }
        return out
    }

    private static func encodeField(_ name: String, _ value: String, _ ln: Int, _ kind: UInt8) throws -> [UInt8] {
        let b: [UInt8]
        do { b = try lineBytes(value) } catch { throw BizError.invalid(at: name, "", errorCode: (error as? BizError)?.errorCode) }
        let vlen = value.unicodeScalars.count
        let pad: [UInt8]
        switch kind {
        case 0x58:
            if b.contains(where: { $0 >= 0x80 && !(0xA1...0xDF).contains($0) }) || b.count != vlen { throw BizError.invalid(at: name, "", errorCode: FixedErrorCodes.valueKindMismatch) }
            pad = [0x20]
        case 0x4D:
            if b.count != 2 * vlen { throw BizError.invalid(at: name, "", errorCode: FixedErrorCodes.valueKindMismatch) }
            pad = EncodingCp932.encodeChar("\u{3000}") ?? []
        case 0x43:
            pad = [0x20]
        default:
            if value.isEmpty { return [UInt8](repeating: 0x20, count: ln) }
            var t = Array(value.utf8)
            var neg = false
            if kind == 0x53 && t.first == 0x2D {
                neg = true
                t.removeFirst()
            }
            if t.isEmpty || !t.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) { throw BizError.invalid(at: name, "", errorCode: FixedErrorCodes.valueNotANumber) }
            var k = 0
            while k < t.count && t[k] == 0x30 { k += 1 }
            var body = Array(t[k...])
            if body.isEmpty { body = [0x30] }
            if body == [0x30] { neg = false }
            let dlen = body.count + (neg ? 1 : 0)
            if dlen > ln { throw BizError.range("桁があふれます", errorCode: FixedErrorCodes.digitsOverflow) }
            let zeros = [UInt8](repeating: 0x30, count: ln - dlen)
            return (neg ? [0x2D] : []) + zeros + body
        }
        if b.count > ln { throw BizError.range("項目の長さを超えています", errorCode: FixedErrorCodes.valueTooLong) }
        var out = b
        for _ in 0..<((ln - b.count) / pad.count) { out.append(contentsOf: pad) }
        return out
    }

    private static func joinBytes(_ spec: String, _ table: [[String]]) throws -> [UInt8] {
        try Bz.needColumns(table, 2)
        let fs = try parseSpec(spec)
        var vals: [[UInt8]: String] = [:]
        var order: [String] = []
        for row in table {
            let k = Array(row[0].utf8)
            if vals[k] != nil { throw BizError.invalid(at: row[0], "", errorCode: FixedErrorCodes.fieldNameMismatch) }
            vals[k] = row[1]
            order.append(row[0])
        }
        let names = Set(fs.filter { !isHidden($0) }.map { Array($0.name.utf8) })
        for k in order where !names.contains(Array(k.utf8)) { throw BizError.invalid(at: k, "", errorCode: FixedErrorCodes.fieldNameMismatch) }
        var buf = [UInt8](repeating: 0x20, count: recLen(fs))
        for f in fs where !isHidden(f) {
            guard let v = vals[Array(f.name.utf8)] else { throw BizError.invalid(at: f.name, "", errorCode: FixedErrorCodes.fieldNameMismatch) }
            let e = try encodeField(f.name, v, f.ln, f.kind)
            buf.replaceSubrange((f.pos - 1)..<(f.pos - 1 + f.ln), with: e)
        }
        return buf
    }

    public static func recordLength(_ spec: String) throws -> Int { do { return recLen(try parseSpec(spec))
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_RECORD_RECORD_LENGTH, [spec])
        }
    }

    public static func split(_ line: String, _ spec: String) throws -> [[String]] { do {
        _ = try parseSpec(spec)
        return try splitBytes(try lineBytes(line), spec)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_RECORD_SPLIT, [line, spec])
        }
    }

    public static func splitHex(_ data: [UInt8], _ spec: String) throws -> [[String]] { do { return try splitBytes(data, spec)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_RECORD_SPLIT_HEX, [data, spec])
        }
    }

    public static func joinHex(_ spec: String, _ table: [[String]]) throws -> [UInt8] { do { return try joinBytes(spec, table)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_RECORD_JOIN_HEX, [spec, table])
        }
    }

    public static func join(_ spec: String, _ table: [[String]]) throws -> String { do {
        let b = try joinBytes(spec, table)
        var out = String.UnicodeScalarView()
        var i = 0
        while i < b.count {
            let (c, n) = EncodingCp932.decodeAt(b, i)
            out.append(c ?? "\u{FFFD}")
            i += n
        }
        return String(out)
        } catch let lookError {
            throw lookAt(lookError, FixedErrorCodes.LOOK_RECORD_JOIN, [spec, table])
        }
    }
}
