// 文字コード変換（encoding.*）: UTF-8・UTF-16・BOM・CP932・EBCDIC・利用者の変換表・置き換え表。

public enum EncodingBom {
    private static func kind(_ d: [UInt8]) -> (String, Int) {
        func starts(_ p: [UInt8]) -> Bool { d.count >= p.count && Array(d[0..<p.count]) == p }
        if starts([0xEF, 0xBB, 0xBF]) { return ("utf8", 3) }
        if starts([0xFF, 0xFE, 0x00, 0x00]) { return ("utf32le", 4) }
        if starts([0x00, 0x00, 0xFE, 0xFF]) { return ("utf32be", 4) }
        if starts([0xFF, 0xFE]) { return ("utf16le", 2) }
        if starts([0xFE, 0xFF]) { return ("utf16be", 2) }
        return ("none", 0)
    }

    public static func detect(_ data: [UInt8]) throws -> String { kind(data).0 }
    public static func strip(_ data: [UInt8]) throws -> [UInt8] { Array(data[kind(data).1...]) }
}

public enum EncodingUtf8 {
    private static func decodeBytes(_ d: [UInt8]) throws -> String {
        var out = String.UnicodeScalarView()
        let n = d.count
        var i = 0
        while i < n {
            let b = UInt32(d[i])
            if b < 0x80 {
                out.append(Unicode.Scalar(b)!)
                i += 1
                continue
            }
            let need: Int
            let lo: UInt8
            let hi: UInt8
            switch b {
            case 0xC2...0xDF: (need, lo, hi) = (1, 0x80, 0xBF)
            case 0xE0: (need, lo, hi) = (2, 0xA0, 0xBF)
            case 0xE1...0xEC, 0xEE, 0xEF: (need, lo, hi) = (2, 0x80, 0xBF)
            case 0xED: (need, lo, hi) = (2, 0x80, 0x9F)
            case 0xF0: (need, lo, hi) = (3, 0x90, 0xBF)
            case 0xF1...0xF3: (need, lo, hi) = (3, 0x80, 0xBF)
            case 0xF4: (need, lo, hi) = (3, 0x80, 0x8F)
            default: throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf8)
            }
            if i + need >= n { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf8) }
            if !(lo <= d[i + 1] && d[i + 1] <= hi) { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf8) }
            if need >= 2 {
                for k in 2...need where !(0x80...0xBF).contains(d[i + k]) { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf8) }
            }
            let o: UInt32
            switch need {
            case 1: o = (b & 0x1F) << 6 | UInt32(d[i + 1] & 0x3F)
            case 2: o = (b & 0x0F) << 12 | UInt32(d[i + 1] & 0x3F) << 6 | UInt32(d[i + 2] & 0x3F)
            default: o = (b & 0x07) << 18 | UInt32(d[i + 1] & 0x3F) << 12 | UInt32(d[i + 2] & 0x3F) << 6 | UInt32(d[i + 3] & 0x3F)
            }
            out.append(Unicode.Scalar(o) ?? "\u{FFFD}")
            i += need + 1
        }
        return String(out)
    }

    public static func encode(_ s: String) throws -> [UInt8] { Array(s.utf8) }
    public static func decode(_ data: [UInt8]) throws -> String { do { return try decodeBytes(data)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_UTF8_DECODE, [data])
        }
    }
    public static func isValid(_ data: [UInt8]) throws -> Bool { (try? decodeBytes(data)) != nil }
}

public enum EncodingUtf16 {
    public static func encode(_ s: String, _ endian: Int, _ bom: Bool) throws -> [UInt8] { do {
        if endian != 0 && endian != 1 { throw BizError.invalid("バイト順が不正です", errorCode: ComErrorCodes.badEnum) }
        var units: [UInt32] = []
        if bom { units.append(0xFEFF) }
        for c in s.unicodeScalars {
            var o = c.value
            if o >= 0x10000 {
                o -= 0x10000
                units.append(0xD800 | (o >> 10))
                units.append(0xDC00 | (o & 0x3FF))
            } else {
                units.append(o)
            }
        }
        var out: [UInt8] = []
        out.reserveCapacity(units.count * 2)
        for u in units {
            if endian == 0 {
                out.append(UInt8(u >> 8))
                out.append(UInt8(u & 0xFF))
            } else {
                out.append(UInt8(u & 0xFF))
                out.append(UInt8(u >> 8))
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_UTF16_ENCODE, [s, endian, bom])
        }
    }

    public static func decode(_ d: [UInt8], _ endian0: Int) throws -> String { do {
        if endian0 < 0 || endian0 > 2 { throw BizError.invalid("バイト順が不正です", errorCode: ComErrorCodes.badEnum) }
        var endian = endian0
        var start = 0
        if endian == 2 {
            if d.count >= 2 && d[0] == 0xFE && d[1] == 0xFF {
                endian = 0
            } else if d.count >= 2 && d[0] == 0xFF && d[1] == 0xFE {
                endian = 1
            } else {
                throw EncodingCore.badAt(0, EncodingErrorCodes.noBom)
            }
            start = 2
        }
        func unit(_ i: Int) -> UInt32 {
            endian == 0 ? UInt32(d[i]) << 8 | UInt32(d[i + 1]) : UInt32(d[i + 1]) << 8 | UInt32(d[i])
        }
        let n = d.count
        var out = String.UnicodeScalarView()
        var i = start
        while i < n {
            if i + 1 >= n { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf16) }
            let u = unit(i)
            if (0xD800...0xDBFF).contains(u) {
                if i + 3 >= n { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf16) }
                let v = unit(i + 2)
                if !(0xDC00...0xDFFF).contains(v) { throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf16) }
                out.append(Unicode.Scalar(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00)) ?? "\u{FFFD}")
                i += 4
            } else if (0xDC00...0xDFFF).contains(u) {
                throw EncodingCore.badAt(i, EncodingErrorCodes.badUtf16)
            } else {
                out.append(Unicode.Scalar(u) ?? "\u{FFFD}")
                i += 2
            }
        }
        return String(out)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_UTF16_DECODE, [d, endian0])
        }
    }
}

public enum EncodingConvert {
    private static let maxMap = 10000

    private static func parseU(_ tok: Cps) -> Unicode.Scalar? {
        guard tok.startsWith(cps("U+")) else { return nil }
        let h = Array(tok[2...])
        if h.count < 4 || h.count > 6 || !h.allSatisfy({ EncodingCore.hexDigits.contains($0) }) { return nil }
        guard let v = UInt32(str(h), radix: 16), v <= 0x10FFFF, !(0xD800...0xDFFF).contains(v) else { return nil }
        return Unicode.Scalar(v)
    }

    static func parseMap(_ m: String) throws -> [Unicode.Scalar: [Unicode.Scalar]] {
        var out: [Unicode.Scalar: [Unicode.Scalar]] = [:]
        if m.isEmpty { return out }
        let items = cps(m).splitBy(cps(";"))
        if items.count > maxMap { throw BizError.range("置き換え表の項目が多すぎます", errorCode: EncodingErrorCodes.tableTooLarge) }
        for (n, item) in items.enumerated() {
            let bad = BizError.invalid(at: "map:\(n + 1)", "", errorCode: EncodingErrorCodes.badReplaceTable)
            guard let i = item.firstIndex(of: "=") else { throw bad }
            let left = Array(item[..<i])
            let right = Array(item[(i + 1)...])
            guard let src = parseU(left) else { throw bad }
            var dst: [Unicode.Scalar] = []
            if !right.isEmpty {
                for tok in right.splitBy(cps(",")) {
                    guard let u = parseU(tok) else { throw bad }
                    dst.append(u)
                }
            }
            if dst.count > 8 || out[src] != nil { throw bad }
            out[src] = dst
        }
        return out
    }

    static func pieces(_ s: String, _ mp: [Unicode.Scalar: [Unicode.Scalar]]) -> [(Int, Unicode.Scalar)] {
        var out: [(Int, Unicode.Scalar)] = []
        for (i, c) in s.unicodeScalars.enumerated() {
            if let r = mp[c] {
                for rc in r { out.append((i, rc)) }
            } else {
                out.append((i, c))
            }
        }
        return out
    }

    public static func applyReplaceTable(_ s: String, _ replaceMap: String) throws -> String { do {
        let mp = try parseMap(replaceMap)
        var out = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            if let rep = mp[c] { out.append(contentsOf: rep) } else { out.append(c) }
        }
        return String(out)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CONVERT_APPLY_REPLACE_TABLE, [s, replaceMap])
        }
    }
}

public enum EncodingCp932 {
    private struct Tables {
        var dec = [UInt16](repeating: 0, count: 0x10000)
        var enc = [UInt16](repeating: 0, count: 0x10000)
    }

    private static func rank(_ code: Int) -> Int {
        let a = code >> 8
        if a == 0x87 { return 1 }
        if a >= 0xFA && a <= 0xFC { return 2 }
        if a == 0xED || a == 0xEE { return 3 }
        return 0
    }

    private static let tables: Tables = {
        var t = Tables()
        for line in EncodingTables.cp932Text.split(separator: "\n", omittingEmptySubsequences: true) {
            if line.first == "#" { continue }
            let f = line.split(separator: " ")
            let code = Int(f[0], radix: 16) ?? 0
            let uni = Int(f[1], radix: 16) ?? 0
            let n = Int(f[2]) ?? 0
            for k in 0..<n { t.dec[code + k] = UInt16(uni + k) }
        }
        for code in 0..<0x10000 {
            let u = Int(t.dec[code])
            if u == 0 { continue }
            let old = Int(t.enc[u])
            if old == 0 || rank(code) < rank(old) || (rank(code) == rank(old) && code < old) { t.enc[u] = UInt16(code) }
        }
        return t
    }()

    static func encodeChar(_ c: Unicode.Scalar) -> [UInt8]? {
        let u = c.value
        if u < 0x80 { return [UInt8(u)] }
        if u >= 0xFF61 && u <= 0xFF9F { return [UInt8(u - 0xFF61 + 0xA1)] }
        if u > 0xFFFF { return nil }
        let code = tables.enc[Int(u)]
        if code == 0 { return nil }
        return [UInt8(code >> 8), UInt8(code & 0xFF)]
    }

    /// 文字の CP932 での幅（バイト数）。変換できなければ nil。text_check・fixed が使う
    static func charWidth(_ c: Unicode.Scalar) -> Int? {
        let u = c.value
        if u < 0x80 || (u >= 0xFF61 && u <= 0xFF9F) { return 1 }
        if u <= 0xFFFF && tables.enc[Int(u)] != 0 { return 2 }
        return nil
    }

    private static func isLead(_ b: UInt8) -> Bool { (0x81...0x9F).contains(b) || (0xE0...0xFC).contains(b) }
    private static func isTrail(_ b: UInt8) -> Bool { (0x40...0x7E).contains(b) || (0x80...0xFC).contains(b) }

    /// i 番目のバイトから 1 文字を読む → (文字 か nil, 使ったバイト数)
    static func decodeAt(_ data: [UInt8], _ i: Int) -> (Unicode.Scalar?, Int) {
        let b = data[i]
        if b <= 0x7F { return (Unicode.Scalar(b), 1) }
        if b >= 0xA1 && b <= 0xDF { return (Unicode.Scalar(UInt32(b) - 0xA1 + 0xFF61), 1) }
        if isLead(b) {
            if i + 1 >= data.count { return (nil, 1) }
            let t = data[i + 1]
            if !isTrail(t) { return (nil, 1) }
            let u = tables.dec[Int(b) << 8 | Int(t)]
            if u == 0 { return (nil, 2) }
            return (Unicode.Scalar(UInt32(u)), 2)
        }
        return (nil, 1)
    }

    public static func encode(_ s: String, _ onError: Int, _ replaceMap: String) throws -> [UInt8] { do {
        try EncodingCore.checkRange(onError, 0, 3, "変換できない文字の扱いが不正です")
        let mp = try EncodingConvert.parseMap(replaceMap)
        var out: [UInt8] = []
        for (pos, c) in EncodingConvert.pieces(s, mp) {
            if let b = encodeChar(c) {
                out.append(contentsOf: b)
            } else {
                switch onError {
                case 0: throw EncodingCore.badAt(pos, EncodingErrorCodes.charNotConvertible)
                case 1: out.append(0x3F)
                case 2: out.append(contentsOf: encodeChar("\u{3013}") ?? [])
                default: break
                }
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CP932_ENCODE, [s, onError, replaceMap])
        }
    }

    public static func findUnconvertible(_ s: String, _ replaceMap: String) throws -> Int { do {
        let mp = try EncodingConvert.parseMap(replaceMap)
        for (pos, c) in EncodingConvert.pieces(s, mp) where encodeChar(c) == nil { return pos }
        return -1
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CP932_FIND_UNCONVERTIBLE, [s, replaceMap])
        }
    }

    public static func decode(_ d: [UInt8], _ onError: Int) throws -> String { do {
        try EncodingCore.checkRange(onError, 0, 2, "読めないバイトの扱いが不正です")
        var out = String.UnicodeScalarView()
        var i = 0
        while i < d.count {
            let (c, n) = decodeAt(d, i)
            if let c = c {
                out.append(c)
            } else {
                if onError == 0 { throw EncodingCore.badAt(i, EncodingErrorCodes.badBytes) }
                if onError == 1 { out.append("\u{FFFD}") }
            }
            i += n
        }
        return String(out)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CP932_DECODE, [d, onError])
        }
    }
}

public enum EncodingEbcdic {
    public static func encode(_ s: String, _ ccsid: Int, _ onError: Int) throws -> [UInt8] { do {
        let c = try EncCodec.ebcdicCodec(ccsid)
        try EncodingCore.checkRange(onError, 0, 2, "変換できない文字の扱いが不正です")
        return try c.encode(cps(s), onError)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_EBCDIC_ENCODE, [s, ccsid, onError])
        }
    }

    public static func decode(_ data: [UInt8], _ ccsid: Int, _ onError: Int) throws -> String { do {
        let c = try EncCodec.ebcdicCodec(ccsid)
        try EncodingCore.checkRange(onError, 0, 2, "読めないバイトの扱いが不正です")
        return try c.decode(data, onError)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_EBCDIC_DECODE, [data, ccsid, onError])
        }
    }

    public static func findUnconvertible(_ s: String, _ ccsid: Int) throws -> Int { do {
        let c = try EncCodec.ebcdicCodec(ccsid)
        let rs = cps(s)
        var i = 0
        while i < rs.count {
            guard let (length, _, _) = c.find(rs, i) else { return i }
            i += length
        }
        return -1
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_EBCDIC_FIND_UNCONVERTIBLE, [s, ccsid])
        }
    }

    public static func isValid(_ data: [UInt8], _ ccsid: Int) throws -> Bool { do {
        let c = try EncCodec.ebcdicCodec(ccsid)
        return (try? c.decode(data, 0)) != nil
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_EBCDIC_IS_VALID, [data, ccsid])
        }
    }
}

public enum EncodingCustom {
    public static func checkTable(_ table: String) throws -> Int { do {
        _ = try EncCodec.parseCustom(table)
        if table.isEmpty { return 0 }
        return cps(table).splitBy(cps(";")).filter { !$0.startsWith(cps("so=")) && !$0.startsWith(cps("si=")) }.count
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CUSTOM_CHECK_TABLE, [table])
        }
    }

    public static func encode(_ s: String, _ table: String, _ onError: Int) throws -> [UInt8] { do {
        let c = try EncCodec.parseCustom(table)
        try EncodingCore.checkRange(onError, 0, 2, "変換できない文字の扱いが不正です")
        return try c.encode(cps(s), onError)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CUSTOM_ENCODE, [s, table, onError])
        }
    }

    public static func decode(_ data: [UInt8], _ table: String, _ onError: Int) throws -> String { do {
        let c = try EncCodec.parseCustom(table)
        try EncodingCore.checkRange(onError, 0, 2, "読めないバイトの扱いが不正です")
        return try c.decode(data, onError)
        } catch let lookError {
            throw lookAt(lookError, EncodingErrorCodes.LOOK_CUSTOM_DECODE, [data, table, onError])
        }
    }
}
