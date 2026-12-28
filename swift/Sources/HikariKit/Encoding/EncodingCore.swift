// 文字コード（encoding）の共通の部品と、バイト列 ⇔ 文字の変換器 EncCodec（内部用）。
// 文字の数え方は Unicode のコードポイント。変換の表は EncodingTables（埋め込み。初回に 1 回だけ解析する）。

enum EncodingCore {
    static func badAt(_ pos: Int, _ code: String) -> BizError { BizError.invalid(at: String(pos), "", errorCode: code) }

    static func checkRange(_ v: Int, _ lo: Int, _ hi: Int, _ msg: String) throws {
        if v < lo || v > hi { throw BizError.invalid(msg, errorCode: ComErrorCodes.badEnum) }
    }

    static let hexDigits = Array("0123456789abcdefABCDEF".unicodeScalars)

    /// ちょうど n 桁の 16 進（大文字小文字どちらも）→ 値
    static func hexTok(_ tok: ArraySlice<Unicode.Scalar>, _ n: Int) -> Int? {
        if tok.count != n || !tok.allSatisfy({ hexDigits.contains($0) }) { return nil }
        return Int(str(tok), radix: 16)
    }

    static func hexTok(_ tok: Cps, _ n: Int) -> Int? { hexTok(tok[...], n) }
}

struct EncEntry {
    var code: Int
    var cps: [UInt32]
    var flag: Int
}

private struct EncVal {
    var code: Int
    var flag: Int
}

final class EncCodec {
    let so: Int
    let si: Int
    let stateful: Bool
    private var sdec: [Int: [UInt32]] = [:]
    private var senc: [[UInt32]: EncVal] = [:]
    private var ddec: [Int: [UInt32]] = [:]
    private var denc: [[UInt32]: EncVal] = [:]
    private var maxseq = 1
    private var leads = Set<Int>()

    private static func put(_ enc: inout [[UInt32]: EncVal], _ cps: [UInt32], _ code: Int, _ flag: Int) {
        if let old = enc[cps], !((flag == 0 && old.flag != 0) || (flag == old.flag && code < old.code)) { return }
        enc[cps] = EncVal(code: code, flag: flag)
    }

    init(_ sentries: [EncEntry], _ dentries: [EncEntry], so: Int, si: Int) {
        self.so = so
        self.si = si
        stateful = so >= 0
        for e in sentries {
            if e.flag == 0 || e.flag == 3, sdec[e.code] == nil { sdec[e.code] = e.cps }
            if e.flag == 0 || e.flag == 1 { EncCodec.put(&senc, e.cps, e.code, e.flag) }
        }
        for e in dentries {
            if e.flag == 0 || e.flag == 3, ddec[e.code] == nil { ddec[e.code] = e.cps }
            if e.flag == 0 || e.flag == 1 { EncCodec.put(&denc, e.cps, e.code, e.flag) }
        }
        for k in senc.keys where k.count > maxseq { maxseq = k.count }
        for k in denc.keys where k.count > maxseq { maxseq = k.count }
        leads = Set(ddec.keys.map { $0 >> 8 })
    }

    /// i 番目の文字から変換できる最長（2 文字、無ければ 1 文字）の組 → (長さ, 'S' か 'D', コード)
    func find(_ s: Cps, _ i: Int) -> (Int, Character, Int)? {
        let lens = maxseq >= 2 ? [2, 1] : [1]
        for length in lens where i + length <= s.count {
            let k = s[i..<(i + length)].map { $0.value }
            if let v = senc[k] { return (length, "S", v.code) }
            if let v = denc[k] { return (length, "D", v.code) }
        }
        return nil
    }

    func encode(_ s: Cps, _ onError: Int) throws -> [UInt8] {
        var out: [UInt8] = []
        var shifted = false
        var i = 0
        while i < s.count {
            guard let (length, kind, code) = find(s, i) else {
                if onError == 0 { throw EncodingCore.badAt(i, EncodingErrorCodes.charNotConvertible) }
                if onError == 1 {
                    if shifted {
                        out.append(UInt8(si))
                        shifted = false
                    }
                    out.append(0x3F)
                }
                i += 1
                continue
            }
            if kind == "S" {
                if shifted {
                    out.append(UInt8(si))
                    shifted = false
                }
                out.append(UInt8(truncatingIfNeeded: code))
            } else {
                if stateful && !shifted {
                    out.append(UInt8(so))
                    shifted = true
                }
                out.append(UInt8(truncatingIfNeeded: code >> 8))
                out.append(UInt8(truncatingIfNeeded: code & 0xFF))
            }
            i += length
        }
        if shifted { out.append(UInt8(si)) }
        return out
    }

    private static func scalar(_ c: UInt32) -> Unicode.Scalar { Unicode.Scalar(c) ?? "\u{FFFD}" }

    func decode(_ d: [UInt8], _ onError: Int) throws -> String {
        var out = String.UnicodeScalarView()
        var shifted = false
        let n = d.count
        var i = 0
        func bad(_ pos: Int, _ length: Int) throws -> Int {
            if onError == 0 { throw EncodingCore.badAt(pos, EncodingErrorCodes.badBytes) }
            if onError == 1 { out.append("\u{FFFD}") }
            return length
        }
        while i < n {
            let b = Int(d[i])
            if stateful {
                if !shifted && b == so {
                    shifted = true
                    i += 1
                    continue
                }
                if b == si {
                    shifted = false
                    i += 1
                    continue
                }
            }
            let inS = sdec[b] != nil
            if shifted || (!stateful && leads.contains(b) && !inS) {
                if i + 1 >= n {
                    i += try bad(i, 1)
                    continue
                }
                if let cps = ddec[b << 8 | Int(d[i + 1])] {
                    for c in cps { out.append(EncCodec.scalar(c)) }
                    i += 2
                } else {
                    i += try bad(i, 2)
                }
                continue
            }
            if let cps = sdec[b] {
                for c in cps { out.append(EncCodec.scalar(c)) }
                i += 1
            } else {
                i += try bad(i, 1)
            }
        }
        if shifted && onError == 0 { throw EncodingCore.badAt(n, EncodingErrorCodes.badBytes) }
        return String(out)
    }

    // ------------------------------------------------------------ EBCDIC の表
    private struct DbItem {
        var cps: [UInt32]
        var flag: Int
    }

    private struct DbTable {
        var order: [Int] = []
        var m: [Int: [DbItem]] = [:]

        mutating func set(_ code: Int, _ items: [DbItem]) {
            if m[code] == nil { order.append(code) }
            m[code] = items
        }

        mutating func del(_ code: Int) {
            if m.removeValue(forKey: code) != nil, let i = order.firstIndex(of: code) { order.remove(at: i) }
        }
    }

    private struct EbcdicData {
        var sb: [Int: [EncEntry]] = [:]
        var db: [Int: DbTable] = [:]
        var cc: [Int: [String: String]] = [:]
    }

    private static func hex(_ s: Substring) -> Int { Int(s, radix: 16) ?? 0 }

    private static func parseCps(_ tok: Substring) -> [UInt32] {
        tok.split(separator: "+", omittingEmptySubsequences: false).map { UInt32(Int($0, radix: 16) ?? 0) }
    }

    private static func fields(_ line: Substring) -> [Substring] {
        line.split(whereSeparator: { $0 == " " || $0 == "\t" })
    }

    private static func buildEbcdic() -> EbcdicData {
        var d = EbcdicData()
        var curKind = ""
        var curNum = 0
        var deltaSeen = Set<Int>()
        for line in EncodingTables.ebcdicText.split(separator: "\n", omittingEmptySubsequences: true) {
            if line.first == "#" { continue }
            if line.first == "[" {
                let end = line.firstIndex(of: "]") ?? line.endIndex
                let head = fields(line[line.index(after: line.startIndex)..<end])
                let rest = end < line.endIndex ? fields(line[line.index(after: end)...]) : []
                curKind = String(head[0])
                curNum = Int(head[1]) ?? 0
                switch curKind {
                case "sbcs":
                    d.sb[curNum] = []
                case "dbcs":
                    if curNum == 930 {
                        d.db[930] = DbTable()
                    } else {
                        var t = DbTable()
                        if let base = d.db[930] {
                            for code in base.order { t.set(code, base.m[code] ?? []) }
                        }
                        d.db[1390] = t
                        deltaSeen = []
                    }
                default:
                    var spec: [String: String] = [:]
                    for x in rest {
                        if let eq = x.firstIndex(of: "=") {
                            spec[String(x[..<eq])] = String(x[x.index(after: eq)...])
                        }
                    }
                    d.cc[curNum] = spec
                }
                continue
            }
            let f = fields(line)
            if curKind == "sbcs" {
                d.sb[curNum, default: []].append(EncEntry(code: hex(f[0]), cps: parseCps(f[1]), flag: Int(f[2]) ?? 0))
                continue
            }
            guard var t = d.db[curNum] else { continue }
            if line.first == "-" {
                t.del(hex(line.dropFirst()))
                d.db[curNum] = t
                continue
            }
            let a = hex(f[0])
            let cps = parseCps(f[1])
            let n = Int(f[2]) ?? 0
            let fl = Int(f[3]) ?? 0
            for k in 0..<n {
                let c = a + k
                if curNum == 1390 && deltaSeen.insert(c).inserted { t.set(c, []) }
                let shifted = cps.map { $0 + UInt32(k) }
                if t.m[c] == nil { t.order.append(c) }
                t.m[c, default: []].append(DbItem(cps: shifted, flag: fl))
            }
            d.db[curNum] = t
        }
        return d
    }

    private static let ebcdic = buildEbcdic()
    private static var codecs: [Int: EncCodec] = [:]

    static func ebcdicCodec(_ ccsid: Int) throws -> EncCodec {
        if ![37, 290, 930, 939, 1390, 1399].contains(ccsid) { throw BizError.invalid("CCSID が不正です", errorCode: ComErrorCodes.badEnum) }
        if let c = codecs[ccsid] { return c }
        let data = ebcdic
        let spec = data.cc[ccsid] ?? [:]
        let sbN = Int(spec["sbcs"] ?? "") ?? 0
        var dent: [EncEntry] = []
        var so = -1
        var si = -1
        if spec["dbcs"] != "-" {
            let dn = Int(spec["dbcs"] ?? "") ?? 0
            if let t = data.db[dn] {
                for code in t.order {
                    for it in t.m[code] ?? [] { dent.append(EncEntry(code: code, cps: it.cps, flag: it.flag)) }
                }
            }
            so = 0x0E
            si = 0x0F
        }
        let c = EncCodec(data.sb[sbN] ?? [], dent, so: so, si: si)
        codecs[ccsid] = c
        return c
    }

    // ------------------------------------------------------------ 利用者の表
    private static let maxTable = 100_000
    private static var customCache: [String: EncCodec] = [:]

    static func parseCustom(_ table: String) throws -> EncCodec {
        if let c = customCache[table] { return c }
        let c = try parseCustomUncached(table)
        if customCache.count > 16 { customCache.removeAll() }
        customCache[table] = c
        return c
    }

    private static func parseCustomUncached(_ table: String) throws -> EncCodec {
        let items: [Cps] = table.isEmpty ? [] : cps(table).splitBy(cps(";"))
        if items.count > maxTable { throw BizError.range("変換表の項目が多すぎます", errorCode: EncodingErrorCodes.tableTooLarge) }
        var so = -1, si = -1
        var sent: [EncEntry] = [], dent: [EncEntry] = []
        var seenS = Set<Int>(), seenD = Set<Int>()
        for (n, item) in items.enumerated() {
            let loc = "table:\(n + 1)"
            let bad = BizError.invalid(at: loc, "", errorCode: EncodingErrorCodes.badConversionTable)
            if item.startsWith(cps("so=")) || item.startsWith(cps("si=")) {
                guard let v = EncodingCore.hexTok(item[3...], 2) else { throw bad }
                if item[1] == "o" {
                    if so >= 0 { throw bad }
                    so = v
                } else {
                    if si >= 0 { throw bad }
                    si = v
                }
                continue
            }
            if item.count < 3 || item[1] != ":" || (item[0] != "s" && item[0] != "d") || !item.contains("=") { throw bad }
            let kind = item[0]
            let rest = Array(item[2...])
            guard let eq = rest.firstIndex(of: "=") else { throw bad }
            let left = Array(rest[..<eq])
            var right = Array(rest[(eq + 1)...])
            var flag = 0
            if let i = right.firstIndex(of: "|") {
                let fl = Array(right[(i + 1)...])
                right = Array(right[..<i])
                if fl != cps("0") && fl != cps("1") && fl != cps("3") { throw bad }
                flag = fl.atoi
            }
            let w = kind == "d" ? 4 : 2
            guard let code = EncodingCore.hexTok(left, w) else { throw bad }
            guard right.startsWith(cps("U+")) else { throw bad }
            let body = Array(right[2...])
            var cpl: [UInt32] = []
            for h in body.splitBy(cps("+")) {
                var v: Int? = nil
                if h.count >= 4 && h.count <= 6 { v = EncodingCore.hexTok(h, h.count) }
                guard let vv = v, vv <= 0x10FFFF, !(0xD800...0xDFFF).contains(vv) else { throw bad }
                cpl.append(UInt32(vv))
            }
            if cpl.count > 2 { throw bad }
            if flag == 0 || flag == 3 {
                if kind == "d" {
                    if seenD.contains(code) { throw bad }
                    seenD.insert(code)
                } else {
                    if seenS.contains(code) { throw bad }
                    seenS.insert(code)
                }
            }
            let e = EncEntry(code: code, cps: cpl, flag: flag)
            if kind == "s" { sent.append(e) } else { dent.append(e) }
        }
        if (so < 0) != (si < 0) || (so >= 0 && so == si) { throw BizError.invalid(at: "table:so", "", errorCode: EncodingErrorCodes.badConversionTable) }
        let sbytes = Set(sent.map { $0.code })
        if so >= 0 && (sbytes.contains(so) || sbytes.contains(si)) { throw BizError.invalid(at: "table:so", "", errorCode: EncodingErrorCodes.badConversionTable) }
        if so < 0 && dent.contains(where: { sbytes.contains($0.code >> 8) }) { throw BizError.invalid(at: "table:lead", "", errorCode: EncodingErrorCodes.badConversionTable) }
        return EncCodec(sent, dent, so: so, si: si)
    }
}
