// 文字の検査（text_check.*）。文字の数え方は Unicode のコードポイント。

enum TextCheckCore {
    static let spaceFull: UInt32 = 0x3000
    static let spaceHalf: UInt32 = 0x20

    @discardableResult
    static func flagsOk(_ flags: Int, _ mx: Int) throws -> Int {
        if flags < 0 || flags > mx { throw BizError.invalid("flags が不正です", errorCode: TextCheckErrorCodes.badFlags) }
        return flags
    }

    static func isInvisible(_ o: UInt32) -> Bool {
        o == 0xAD || o == 0x061C || o == 0x180E || o == 0xFEFF || (0x200B...0x200F).contains(o)
            || (0x202A...0x202E).contains(o) || (0x2060...0x2064).contains(o) || (0x2066...0x206F).contains(o)
    }

    static func isCtl(_ o: UInt32, _ flags: Int) -> Bool {
        if flags & 1 != 0 && ((o <= 0x1F && !(o == 9 || o == 10 || o == 13)) || o == 0x7F || (0x80...0x9F).contains(o)) { return true }
        if flags & 2 != 0 && (o == 9 || o == 10 || o == 13) { return true }
        if flags & 4 != 0 && isInvisible(o) { return true }
        return flags & 8 != 0 && ((0xE000...0xF8FF).contains(o) || (0xF0000...0xFFFFD).contains(o) || (0x100000...0x10FFFD).contains(o))
    }
}

public enum TextCheckClean {
    private typealias C = TextCheckCore
    private static let bom = Unicode.Scalar(0xFEFF)!

    private static func isWs(_ o: UInt32, _ scope: Int) -> Bool {
        if scope == 0 { return o == 0x20 || o == 0x3000 || o == 0xA0 || o == 0x09 }
        return (0x09...0x0D).contains(o) || o == 0x20 || o == 0x85 || o == 0xA0 || o == 0x1680 || o == 0x2028 || o == 0x2029
            || o == 0x202F || o == 0x205F || o == 0x3000 || (0x2000...0x200A).contains(o)
    }

    private static func checkScope(_ scope: Int) throws {
        if scope != 0 && scope != 1 { throw BizError.invalid("空白の範囲の番号が不正です", errorCode: ComErrorCodes.badEnum) }
    }

    public static func trim(_ s: String, _ scope: Int, _ mode: Int) throws -> String { do {
        try checkScope(scope)
        if mode < 0 || mode > 2 { throw BizError.invalid("取り除く側の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let rs = cps(s)
        var a = 0
        var b = rs.count
        if mode == 0 || mode == 1 { while a < b && isWs(rs[a].value, scope) { a += 1 } }
        if mode == 0 || mode == 2 { while b > a && isWs(rs[b - 1].value, scope) { b -= 1 } }
        return str(rs[a..<b])
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_CLEAN_TRIM, [s, scope, mode])
        }
    }

    public static func squeezeSpaces(_ s: String, _ scope: Int, _ keep: Int) throws -> String { do {
        try checkScope(scope)
        if keep != 0 && keep != 1 { throw BizError.invalid("残し方の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let rs = cps(s)
        var out: Cps = []
        var i = 0
        while i < rs.count {
            if isWs(rs[i].value, scope) {
                var j = i
                while j < rs.count && isWs(rs[j].value, scope) { j += 1 }
                out.append(keep == 0 ? " " : rs[i])
                i = j
            } else {
                out.append(rs[i])
                i += 1
            }
        }
        return str(out)
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_CLEAN_SQUEEZE_SPACES, [s, scope, keep])
        }
    }

    public static func normalizeNewline(_ s: String, _ style: Int) throws -> String { do {
        if style < 0 || style > 2 { throw BizError.invalid("改行の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let nl: Cps = [cps("\r\n"), cps("\n"), cps("\r")][style]
        let rs = cps(s)
        var b: Cps = []
        var i = 0
        while i < rs.count {
            if rs[i] == "\r" {
                b.append(contentsOf: nl)
                i += (i + 1 < rs.count && rs[i + 1] == "\n") ? 2 : 1
            } else if rs[i] == "\n" {
                b.append(contentsOf: nl)
                i += 1
            } else {
                b.append(rs[i])
                i += 1
            }
        }
        return str(b)
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_CLEAN_NORMALIZE_NEWLINE, [s, style])
        }
    }

    public static func hasBom(_ s: String) throws -> Bool { s.unicodeScalars.first == bom }

    public static func stripBom(_ s: String) throws -> String {
        var u = s.unicodeScalars
        if u.first == bom { u.removeFirst() }
        return String(u)
    }

    public static func addBom(_ s: String) throws -> String {
        if s.unicodeScalars.first == bom { return s }
        var u = String.UnicodeScalarView()
        u.append(bom)
        u.append(contentsOf: s.unicodeScalars)
        return String(u)
    }

    public static func removeControl(_ s: String, _ flags: Int) throws -> String { do {
        try C.flagsOk(flags, 15)
        return str(s.unicodeScalars.filter { !C.isCtl($0.value, flags) })
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_CLEAN_REMOVE_CONTROL, [s, flags])
        }
    }
}

public enum TextCheckKind {
    private typealias C = TextCheckCore

    private static func zkana(_ o: UInt32) -> Bool { (0x30A1...0x30FA).contains(o) || (0x30FC...0x30FE).contains(o) }
    private static func hkana(_ o: UInt32) -> Bool { (0xFF66...0xFF9F).contains(o) }
    private static func hira(_ o: UInt32) -> Bool { (0x3041...0x3096).contains(o) || o == 0x309D || o == 0x309E || o == 0x30FC }

    private static func alnumCh(_ o: UInt32, _ width: Int, _ letters: Bool) -> Bool {
        let half = (0x30...0x39).contains(o) || (letters && ((0x41...0x5A).contains(o) || (0x61...0x7A).contains(o)))
        let full = (0xFF10...0xFF19).contains(o) || (letters && ((0xFF21...0xFF3A).contains(o) || (0xFF41...0xFF5A).contains(o)))
        switch width {
        case 0: return half
        case 1: return full
        default: return half || full
        }
    }

    private static func code(_ c: Unicode.Scalar) -> Int? {
        guard let b = EncodingCp932.encodeChar(c), b.count == 2 else { return nil }
        return Int(b[0]) << 8 | Int(b[1])
    }

    private static func level(_ c: Unicode.Scalar) -> Int {
        let u = c.value
        if u < 0x80 || (0xFF61...0xFF9F).contains(u) { return 0 }
        guard let cd = code(c) else { return -1 }
        let lead = cd >> 8
        let trail = cd & 0xFF
        let base = lead <= 0x9F ? 0x81 : 0xC1
        var row = (lead - base) * 2 + 1
        if trail >= 0x9F { row += 1 }
        switch row {
        case 1...8: return 1
        case 16...47: return 2
        case 48...84: return 3
        default: return 4
        }
    }

    private static func postalDigits(_ s: String, _ style: Int) throws -> Cps? {
        if style < 0 || style > 2 { throw BizError.invalid("形の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let r = cps(s)
        let d: Cps
        if r.count == 8 && r[3] == "-" && (style == 0 || style == 2) {
            d = Array(r[0..<3]) + Array(r[4...])
        } else if r.count == 7 && (style == 1 || style == 2) {
            d = r
        } else {
            return nil
        }
        return d.allSatisfy({ $0.value >= 0x30 && $0.value <= 0x39 }) ? d : nil
    }

    private static let atext = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~".unicodeScalars)
    private static let labelSet = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-".unicodeScalars)

    public static func isZenkakuKana(_ s: String, _ flags: Int) throws -> Bool { do {
        try C.flagsOk(flags, 3)
        if s.isEmpty { return false }
        for c in s.unicodeScalars {
            let o = c.value
            if zkana(o) || (flags & 1 != 0 && (o == C.spaceFull || o == C.spaceHalf)) || (flags & 2 != 0 && o == 0x30FB) { continue }
            return false
        }
        return true
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_ZENKAKU_KANA, [s, flags])
        }
    }

    public static func isHankakuKana(_ s: String, _ flags: Int) throws -> Bool { do {
        try C.flagsOk(flags, 7)
        if s.isEmpty { return false }
        for c in s.unicodeScalars {
            let o = c.value
            if hkana(o) || (flags & 1 != 0 && o == C.spaceHalf) || (flags & 2 != 0 && o == 0xFF65)
                || (flags & 4 != 0 && (0xFF61...0xFF64).contains(o)) { continue }
            return false
        }
        return true
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_HANKAKU_KANA, [s, flags])
        }
    }

    public static func isHiragana(_ s: String, _ flags: Int) throws -> Bool { do {
        try C.flagsOk(flags, 3)
        if s.isEmpty { return false }
        for c in s.unicodeScalars {
            let o = c.value
            if hira(o) || (flags & 1 != 0 && (o == C.spaceFull || o == C.spaceHalf)) || (flags & 2 != 0 && o == 0x30FB) { continue }
            return false
        }
        return true
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_HIRAGANA, [s, flags])
        }
    }

    private static func isAlnumImpl(_ s: String, _ width: Int, _ letters: Bool) throws -> Bool {
        if width < 0 || width > 2 { throw BizError.invalid("幅の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        if s.isEmpty { return false }
        return s.unicodeScalars.allSatisfy { alnumCh($0.value, width, letters) }
    }

    public static func isAlnum(_ s: String, _ width: Int) throws -> Bool { do { return try isAlnumImpl(s, width, true)
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_ALNUM, [s, width])
        }
    }
    public static func isDigits(_ s: String, _ width: Int) throws -> Bool { do { return try isAlnumImpl(s, width, false)
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_DIGITS, [s, width])
        }
    }

    public static func findPlatformDependent(_ s: String) throws -> Int {
        for (i, c) in s.unicodeScalars.enumerated() {
            if let cd = code(c), [0x87, 0xFA, 0xFB, 0xFC].contains(cd >> 8) { return i }
        }
        return -1
    }

    public static func jisLevel(_ ch: String) throws -> Int { do {
        let u = cps(ch)
        if u.count != 1 { throw BizError.invalid("1 文字ではありません", errorCode: TextCheckErrorCodes.notOneChar) }
        return level(u[0])
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_JIS_LEVEL, [ch])
        }
    }

    public static func isJisX0208(_ s: String, _ maxLevel: Int, _ singleByte: Bool) throws -> Bool { do {
        if maxLevel != 1 && maxLevel != 2 { throw BizError.invalid("水準が不正です", errorCode: TextCheckErrorCodes.badLevel) }
        if s.isEmpty { return false }
        for c in s.unicodeScalars {
            switch level(c) {
            case 0: if !singleByte { return false }
            case 1, 2: break
            case 3: if maxLevel < 2 { return false }
            default: return false
            }
        }
        return true
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_JIS_X0208, [s, maxLevel, singleByte])
        }
    }

    public static func findNonbmp(_ s: String) throws -> Int {
        s.unicodeScalars.enumerated().first { $0.element.value >= 0x10000 }?.offset ?? -1
    }

    public static func countNonbmp(_ s: String) throws -> Int { s.unicodeScalars.filter { $0.value >= 0x10000 }.count }

    public static func findControl(_ s: String, _ flags: Int) throws -> Int { do {
        try C.flagsOk(flags, 15)
        return s.unicodeScalars.enumerated().first { C.isCtl($0.element.value, flags) }?.offset ?? -1
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_FIND_CONTROL, [s, flags])
        }
    }

    public static func isPostalCode(_ s: String, _ style: Int) throws -> Bool { do { return try postalDigits(s, style) != nil
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_POSTAL_CODE, [s, style])
        }
    }

    public static func formatPostalCode(_ s: String, _ hyphen: Bool) throws -> String { do {
        guard let d = try postalDigits(s, 2) else { throw BizError.invalid("郵便番号の形ではありません", errorCode: TextCheckErrorCodes.badPostalFormat) }
        if hyphen { return str(d[0..<3]) + "-" + str(d[3...]) }
        return str(d)
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_FORMAT_POSTAL_CODE, [s, hyphen])
        }
    }

    public static func isEmail(_ s: String, _ legacy: Bool) throws -> Bool {
        let u = cps(s)
        if u.filter({ $0 == "@" }).count != 1 || u.count > 254 { return false }
        let i = u.firstIndex(of: "@") ?? 0
        let local = Array(u[..<i])
        let domain = Array(u[(i + 1)...])
        if local.isEmpty || local.count > 64 || domain.isEmpty || domain.count > 253 { return false }
        if local.contains(where: { $0 != "." && !atext.contains($0) }) { return false }
        if !legacy && (local[0] == "." || local[local.count - 1] == "." || local.contains(seq: cps(".."))) { return false }
        let labels = domain.splitBy(cps("."))
        if labels.count < 2 { return false }
        for lr in labels {
            if lr.isEmpty || lr.count > 63 || lr[0] == "-" || lr[lr.count - 1] == "-" { return false }
            if lr.contains(where: { !labelSet.contains($0) }) { return false }
        }
        let last = labels[labels.count - 1]
        return !last.allSatisfy({ $0.value >= 0x30 && $0.value <= 0x39 })
    }

    public static func isKanaName(_ s: String, _ kind: Int, _ sep: Int) throws -> Bool { do {
        if kind < 0 || kind > 2 || sep < 0 || sep > 2 { throw BizError.invalid("種類・区切りの番号が不正です", errorCode: ComErrorCodes.badEnum) }
        func ok(_ o: UInt32) -> Bool { kind == 0 ? zkana(o) : (kind == 1 ? hkana(o) : hira(o)) }
        func part(_ p: ArraySlice<Unicode.Scalar>) -> Bool { !p.isEmpty && p.allSatisfy { ok($0.value) } }
        let rs = cps(s)
        let spaces = rs.indices.filter { rs[$0].value == C.spaceHalf || rs[$0].value == C.spaceFull }
        if spaces.isEmpty { return (sep == 1 || sep == 2) && part(rs[...]) }
        if spaces.count != 1 || sep == 1 { return false }
        let i = spaces[0]
        return part(rs[..<i]) && part(rs[(i + 1)...])
        } catch let lookError {
            throw lookAt(lookError, TextCheckErrorCodes.LOOK_KIND_IS_KANA_NAME, [s, kind, sep])
        }
    }
}
