// hiercode.code: 階層コード（段ごとの桁数で決まる 01-02-003 のようなコード）。コードの定義は spec（widths・sep・pad・chars）。

public enum HierCode {
    private static let seps = ["", "-", ".", "/", "_", ":"]
    private static let known = ["widths", "sep", "pad", "chars"]
    private static let levelMax = 8
    private static let widthMax = 6
    private static let totalMax = 24
    private static let alnum = cps("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    private struct Cfg {
        var w: [Int]
        var sep: Cps
        var pad: Int
        var alnum: Bool
        var K: Int
    }

    private static func splitScalars(_ s: Cps, _ sep: Unicode.Scalar) -> [Cps] {
        var parts: [Cps] = []
        var cur: Cps = []
        for c in s {
            if c == sep {
                parts.append(cur)
                cur = []
            } else {
                cur.append(c)
            }
        }
        parts.append(cur)
        return parts
    }

    private static func cfg(_ spec: String) throws -> Cfg {
        let sp = try Bz.parseSpec(spec, allowed: known, required: ["widths"])
        let ws = splitScalars(cps(sp.get("widths")!), ",")
        if !ws.allSatisfy({ $0.count == 1 && $0[0].value >= 48 && $0[0].value <= 57 }) || ws.count > levelMax {
            throw BizError.invalid(at: "widths", "widths の書き方が不正です", errorCode: HiercodeErrorCodes.badWidths)
        }
        let w = ws.map { Int($0[0].value - 48) }
        if w.min()! < 1 || w.max()! > widthMax || w.reduce(0, +) > totalMax {
            throw BizError.invalid(at: "widths", "widths の範囲が不正です", errorCode: HiercodeErrorCodes.badWidths)
        }
        let sepS = sp.get("sep") ?? ""
        if !seps.contains(where: { same($0, sepS) }) { throw BizError.invalid(at: "sep", "sep が不正です", errorCode: HiercodeErrorCodes.badSep) }
        let pad = try Bz.specInt(sp, "pad", lo: 0, hi: 1, default: 0)
        let ch = sp.get("chars") ?? "digit"
        if !(same(ch, "digit") || same(ch, "alnum")) { throw BizError.invalid(at: "chars", "chars は digit か alnum です", errorCode: HiercodeErrorCodes.badChars) }
        return Cfg(w: w, sep: cps(sepS), pad: pad, alnum: same(ch, "alnum"), K: w.count)
    }

    private static func okseg(_ s: Cps, _ w: Int, _ c: Cfg) -> Bool {
        if s.count != w { return false }
        for ch in s {
            if c.alnum {
                if !alnum.contains(ch) { return false }
            } else if !(ch.value >= 48 && ch.value <= 57) {
                return false
            }
        }
        return true
    }

    private static func zeros(_ w: Int) -> Cps { Cps(repeating: "0", count: w) }

    /// コード → 段ごとの文字列の配列。誤りは !INVALID
    private static func parseCode(_ code: String, _ c: Cfg) throws -> [Cps] {
        let cc = cps(code)
        if cc.isEmpty { throw BizError.invalid("コードが空です", errorCode: HiercodeErrorCodes.codeEmpty) }
        var parts: [Cps]
        if !c.sep.isEmpty {
            parts = splitScalars(cc, c.sep[0])
        } else {
            let n = cc.count
            var tot = 0
            var cuts: [Int] = []
            for w in c.w {
                tot += w
                cuts.append(tot)
            }
            let L: Int
            if c.pad == 1 {
                if n != tot { throw BizError.invalid("コードの長さが不正です", errorCode: HiercodeErrorCodes.badCodeLength) }
                L = c.K
            } else {
                guard let i = cuts.firstIndex(of: n) else { throw BizError.invalid("コードの長さが不正です", errorCode: HiercodeErrorCodes.badCodeLength) }
                L = i + 1
            }
            parts = []
            var pos = 0
            for i in 0..<L {
                parts.append(Array(cc[pos..<Swift.min(pos + c.w[i], cc.count)]))
                pos += c.w[i]
            }
        }
        if c.pad == 1 {
            if parts.count != c.K { throw BizError.invalid("段の数が不正です", errorCode: HiercodeErrorCodes.badLevelCount) }
        } else if parts.count > c.K {
            throw BizError.invalid("段の数が不正です", errorCode: HiercodeErrorCodes.badLevelCount)
        }
        for (i, s) in parts.enumerated() where !okseg(s, c.w[i], c) {
            throw BizError.invalid("段の書き方が不正です", errorCode: HiercodeErrorCodes.badSegment)
        }
        var segs = parts
        if c.pad == 1 {
            while let l = segs.last, l == zeros(c.w[segs.count - 1]) { segs.removeLast() }
        }
        if segs.isEmpty { throw BizError.invalid("コードが全部 0 です", errorCode: HiercodeErrorCodes.zeroSegment) }
        for (i, s) in segs.enumerated() where s == zeros(c.w[i]) {
            throw BizError.invalid("段が 0 です", errorCode: HiercodeErrorCodes.zeroSegment)
        }
        return segs
    }

    private static func fmtCode(_ segs: [Cps], _ c: Cfg) -> String {
        var parts = segs
        if c.pad == 1 {
            var i = parts.count
            while i < c.K {
                parts.append(zeros(c.w[i]))
                i += 1
            }
        }
        var out: Cps = []
        for (i, p) in parts.enumerated() {
            if i > 0 { out.append(contentsOf: c.sep) }
            out.append(contentsOf: p)
        }
        return str(out)
    }

    private static func segval(_ s: Cps, _ c: Cfg) -> Int {
        var v = 0
        for ch in s {
            let x = Int(ch.value)
            let dv = x >= 48 && x <= 57 ? x - 48 : x - 65 + 10
            v = v * (c.alnum ? 36 : 10) + dv
        }
        return v
    }

    private static func segstr(_ v: Int, _ w: Int, _ c: Cfg) throws -> Cps {
        if v < 1 { throw BizError.invalid("段の番号は 1 以上です") }
        var s: Cps
        if c.alnum {
            var digs: Cps = []
            var x = v
            while x > 0 {
                digs.append(alnum[x % 36])
                x /= 36
            }
            s = digs.reversed()
        } else {
            s = cps(String(v))
        }
        if s.count > w { throw BizError.range("段の桁数に入りません", errorCode: HiercodeErrorCodes.segmentOverflow) }
        return Cps(repeating: "0", count: w - s.count) + s
    }

    public static func validate(_ code: String, _ spec: String) throws -> Bool { do {
        let c = try cfg(spec)
        do {
            _ = try parseCode(code, c)
            return true
        } catch let e as BizError where e.kind == .invalid && e.location == nil {
            return false
        }
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_VALIDATE, [code, spec])
        }
    }

    public static func level(_ code: String, _ spec: String) throws -> Int { do {
        let c = try cfg(spec)
        return try parseCode(code, c).count
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_LEVEL, [code, spec])
        }
    }

    public static func segments(_ code: String, _ spec: String) throws -> [String] { do {
        let c = try cfg(spec)
        return try parseCode(code, c).map { str($0) }
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_SEGMENTS, [code, spec])
        }
    }

    public static func join(_ segments: [String], _ spec: String) throws -> String { do {
        let c = try cfg(spec)
        let segs = try Bz.needList(segments)
        if segs.isEmpty || segs.count > c.K { throw BizError.invalid("段の数が不正です", errorCode: HiercodeErrorCodes.badLevelCount) }
        var cs: [Cps] = []
        for (i, s) in segs.enumerated() {
            let x = cps(s)
            if !okseg(x, c.w[i], c) || x == zeros(c.w[i]) { throw BizError.invalid("段の書き方が不正です", errorCode: HiercodeErrorCodes.badSegment) }
            cs.append(x)
        }
        return fmtCode(cs, c)
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_JOIN, [segments, spec])
        }
    }

    public static func parent(_ code: String, _ spec: String) throws -> String? { do {
        let c = try cfg(spec)
        let segs = try parseCode(code, c)
        if segs.count == 1 { return nil }
        return fmtCode(Array(segs.dropLast()), c)
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_PARENT, [code, spec])
        }
    }

    public static func ancestors(_ code: String, _ spec: String) throws -> [String] { do {
        let c = try cfg(spec)
        let segs = try parseCode(code, c)
        var out: [String] = []
        var k = segs.count - 1
        while k >= 1 {
            out.append(fmtCode(Array(segs[0..<k]), c))
            k -= 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_ANCESTORS, [code, spec])
        }
    }

    public static func isAncestor(_ a: String, _ b: String, _ spec: String) throws -> Bool { do {
        let c = try cfg(spec)
        let sa = try parseCode(a, c)
        let sb = try parseCode(b, c)
        return sa.count < sb.count && Array(sb[0..<sa.count]) == sa
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_IS_ANCESTOR, [a, b, spec])
        }
    }

    public static func sort(_ codes: [String], _ spec: String) throws -> [String] { do {
        let c = try cfg(spec)
        let cs = try Bz.needList(codes)
        var keyed: [([Cps], Int)] = []
        for (i, x) in cs.enumerated() { keyed.append((try parseCode(x, c), i)) }
        keyed.sort { a, b in
            if a.0 != b.0 {
                return a.0.lexicographicallyPrecedes(b.0) { $0.lexicographicallyPrecedes($1) }
            }
            return a.1 < b.1
        }
        return keyed.map { cs[$0.1] }
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_SORT, [codes, spec])
        }
    }

    public static func toTable(_ codes: [String], _ spec: String) throws -> [[String]] { do {
        let c = try cfg(spec)
        let cs = try Bz.needList(codes)
        var out: [[String]] = []
        for x in cs {
            let segs = try parseCode(x, c)
            out.append([x, segs.count > 1 ? fmtCode(Array(segs.dropLast()), c) : ""])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_TO_TABLE, [codes, spec])
        }
    }

    public static func fromTable(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let c = try cfg(spec)
        let t = try LoadedTree(try Bz.needRows(table))
        var out: [[String]] = []
        var stack: [(Int, Int, [Cps])] = []
        var i = t.roots.count - 1
        while i >= 0 {
            stack.append((t.roots[i], i + 1, []))
            i -= 1
        }
        while let (k, no, psegs) = stack.popLast() {
            let L = psegs.count + 1
            if L > c.K { throw BizError.range("段の数が多すぎます", errorCode: HiercodeErrorCodes.tooManyLevels) }
            let segs = psegs + [try segstr(no, c.w[L - 1], c)]
            out.append([t.ids[k], fmtCode(segs, c)])
            let ch = t.kids[k]
            var j = ch.count - 1
            while j >= 0 {
                stack.append((ch[j], j + 1, segs))
                j -= 1
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_FROM_TABLE, [table, spec])
        }
    }

    public static func nextSibling(_ codes: [String], _ parent: String, _ spec: String, _ fill: Int) throws -> String { do {
        let c = try cfg(spec)
        if fill < 0 || fill > 1 { throw BizError.invalid("fill は 0 か 1 です", errorCode: ComErrorCodes.badEnum) }
        var cs: [[Cps]] = []
        for x in try Bz.needList(codes) { cs.append(try parseCode(x, c)) }
        let psegs: [Cps] = parent.isEmpty ? [] : try parseCode(parent, c)
        let L = psegs.count + 1
        if L > c.K { throw BizError.range("段の数が多すぎます", errorCode: HiercodeErrorCodes.tooManyLevels) }
        var used = Set<Int>()
        for s in cs where s.count == L && Array(s[0..<(L - 1)]) == psegs {
            used.insert(segval(s[s.count - 1], c))
        }
        var v: Int
        if fill == 0 {
            v = (used.max() ?? 0) + 1
        } else {
            v = 1
            while used.contains(v) { v += 1 }
        }
        return fmtCode(psegs + [try segstr(v, c.w[L - 1], c)], c)
        } catch let lookError {
            throw lookAt(lookError, HiercodeErrorCodes.LOOK_CODE_NEXT_SIBLING, [codes, parent, spec, fill])
        }
    }
}
