/// 同一判定の共通部分（spec の解釈・正規化・点の付け方）。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。
enum DoitsuCore {
    typealias S = [UInt32]

    struct Field {
        let col: Int
        let kind: String
        let weight: Int
    }

    struct Spec {
        var fields: [Field] = []
        var threshold = 80
        var block: [Field] = []
        var maxPairs = 1_000_000
    }

    static let kinds: Set<String> = ["exact", "company", "person", "kana", "address", "phone", "postal", "similar"]

    static func bad(_ m: String, errorCode: String) -> HikariKitDoitsuError { HikariKitDoitsuError(m, errorCode: errorCode) }

    static func scalars(_ s: String) -> S { s.unicodeScalars.map { $0.value } }

    static func split(_ s: S, _ sep: UInt32) -> [S] {
        var out: [S] = []
        var cur: S = []
        for c in s {
            if c == sep {
                out.append(cur)
                cur = []
            } else {
                cur.append(c)
            }
        }
        out.append(cur)
        return out
    }

    /// 先頭が 0 でない半角数字だけの文字列（最大 maxLen 桁）なら数値
    static func number(_ s: S, maxLen: Int) -> Int? {
        if s.isEmpty || s.count > maxLen || s[0] == 0x30 { return nil }
        var v = 0
        for c in s {
            if c < 0x30 || c > 0x39 { return nil }
            v = v * 10 + Int(c - 0x30)
        }
        return v
    }

    static func kindName(_ s: S) -> String? {
        if s.isEmpty || s.contains(where: { $0 < 0x61 || $0 > 0x7A }) { return nil }
        var str = String.UnicodeScalarView()
        for c in s { str.append(Unicode.Scalar(c)!) }
        let k = String(str)
        return kinds.contains(k) ? k : nil
    }

    static func parseFields(_ v: S, _ valueMax: Int, _ valueLen: Int, _ msg: String, _ errorCode: String) throws -> [Field] {
        var out: [Field] = []
        for x in split(v, 0x2C) {
            let p = split(x, 0x3A)
            guard p.count == 3, let col = number(p[0], maxLen: 9), let kind = kindName(p[1]),
                  let w = number(p[2], maxLen: valueLen), w <= valueMax else { throw bad(msg, errorCode: errorCode) }
            out.append(Field(col: col, kind: kind, weight: w))
        }
        return out
    }

    static func parseSpec(_ spec: String, _ allowed: [String]) throws -> Spec {
        var seen: [String: S] = [:]
        for part in split(scalars(spec), 0x3B) {
            guard let i = part.firstIndex(of: 0x3D) else { throw bad("spec は 名前=値 を ; でつなぐ", errorCode: DoitsuErrorCodes.specSyntax) }
            var nm = String.UnicodeScalarView()
            for c in part[..<i] { nm.append(Unicode.Scalar(c)!) }
            let name = String(nm)
            if !allowed.contains(name) || seen[name] != nil { throw bad("spec の名前が不正です: " + name, errorCode: DoitsuErrorCodes.badSpecName) }
            seen[name] = Array(part[(i + 1)...])
        }
        guard let fv = seen["fields"] else { throw bad("spec に fields がありません", errorCode: DoitsuErrorCodes.missingFields) }
        var sp = Spec()
        sp.fields = try parseFields(fv, 1000, 4, "fields は 列:種類:重み を , でつなぐ", DoitsuErrorCodes.badFields)
        if sp.fields.count > 100 { throw bad("fields が多すぎます", errorCode: DoitsuErrorCodes.tooManyFields) }
        if let v = seen["threshold"] {
            guard let t = number(v, maxLen: 3), t <= 100 else { throw bad("threshold は 1〜100", errorCode: DoitsuErrorCodes.badThreshold) }
            sp.threshold = t
        }
        if let v = seen["block"] {
            sp.block = try parseFields(v, 20, 2, "block は 列:種類:長さ を , でつなぐ", DoitsuErrorCodes.badBlock)
            if sp.block.count > 10 { throw bad("block が多すぎます", errorCode: DoitsuErrorCodes.tooManyBlocks) }
        }
        if let v = seen["max_pairs"] {
            guard let m = number(v, maxLen: 8), m <= 10_000_000 else { throw bad("max_pairs は 1〜10000000", errorCode: DoitsuErrorCodes.badMaxPairs) }
            sp.maxPairs = m
        }
        return sp
    }

    static func digits(_ s: String) -> S {
        var out: S = []
        for c in s.unicodeScalars.map({ $0.value }) {
            let d = (c >= 0xFF10 && c <= 0xFF19) ? c - 0xFEE0 : c
            if d >= 0x30 && d <= 0x39 { out.append(d) }
        }
        return out
    }

    static func normalize(_ kind: String, _ v: String) throws -> S {
        switch kind {
        case "exact": return scalars(v)
        case "company": return scalars(try Nayose.normalizeCompany(v, flags: Nayose.standard, corpMode: Nayose.corpRemove))
        case "person": return scalars(try Nayose.normalizePerson(v, flags: Nayose.standard))
        case "kana": return scalars(try Nayose.normalizeKana(v, flags: Nayose.loose))
        case "address": return scalars(try Nayose.normalizeAddress(v, flags: Nayose.standard))
        case "similar": return scalars(try Nayose.normalizeText(v, flags: Nayose.standard))
        case "phone":
            var d = digits(v)
            let t = scalars(v).drop(while: { $0 == 0x20 || $0 == 0x3000 })
            if let f = t.first, f == 0x2B || f == 0xFF0B, d.count >= 2, d[0] == 0x38, d[1] == 0x31 {
                d = [0x30] + d[2...]
            }
            return d
        default:  // postal
            let d = digits(v)
            return d.count == 7 ? d : []
        }
    }

    static func lev(_ x: S, _ y: S) -> Int {
        var a = x, b = y
        if a.count < b.count { swap(&a, &b) }
        var prev = Array(0...b.count)
        for i in stride(from: 1, through: a.count, by: 1) {
            var cur = [Int](repeating: 0, count: b.count + 1)
            cur[0] = i
            let ca = a[i - 1]
            for j in stride(from: 1, through: b.count, by: 1) {
                let cost = ca == b[j - 1] ? 0 : 1
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            }
            prev = cur
        }
        return prev[b.count]
    }

    static func similar(_ a: S, _ b: S) -> Int {
        let n = max(a.count, b.count)
        return 100 * (n - lev(a, b)) / n
    }

    static func splitDigit(_ s: S) -> (S, S) {
        if let i = s.firstIndex(where: { $0 >= 0x30 && $0 <= 0x39 }) { return (Array(s[..<i]), Array(s[i...])) }
        return (s, [])
    }

    static func points(_ kind: String, _ a: S, _ b: S) -> Int {
        switch kind {
        case "exact": return a == b ? 100 : 0
        case "phone":
            if a == b { return 100 }
            return a.count >= 4 && b.count >= 4 && a.suffix(4) == b.suffix(4) ? 30 : 0
        case "postal":
            if a == b { return 100 }
            return a.prefix(3) == b.prefix(3) ? 30 : 0
        case "address":
            if a == b { return 100 }
            let (pa, ta) = splitDigit(a)
            let (pb, tb) = splitDigit(b)
            if (ta.isEmpty && tb.isEmpty) || ta == tb { return similar(a, b) }
            return pa == pb ? 50 : 0
        default: return similar(a, b)
        }
    }

    static func cell(_ row: [String], _ col: Int) -> String { col <= row.count ? row[col - 1] : "" }

    static func normRow(_ row: [String], _ fields: [Field]) throws -> [S] {
        try fields.map { try normalize($0.kind, cell(row, $0.col)) }
    }

    static func score(_ na: [S], _ nb: [S], _ fields: [Field]) -> (Int, [Int?]) {
        var total = 0
        var wsum = 0
        var per: [Int?] = []
        for (i, f) in fields.enumerated() {
            let x = na[i], y = nb[i]
            if x.isEmpty || y.isEmpty {
                per.append(nil)
                continue
            }
            let p = points(f.kind, x, y)
            per.append(p)
            total += p * f.weight
            wsum += f.weight
        }
        return (wsum > 0 ? total / wsum : 0, per)
    }

    static func fmtPer(_ fields: [Field], _ per: [Int?]) -> String {
        zip(fields, per).map { "\($0.col):" + ($1.map { String($0) } ?? "-") }.joined(separator: ",")
    }
}

/// 2 件の似ている度合いの点数。
public enum Score {
    /// 1 件 `a`・`b`（文字列の並び）を `spec`（`fields=列:種類:重み,…`）で比べる。
    /// - Throws: `HikariKitDoitsuError`（spec が不正のとき）
    public static func pair(_ a: [String], _ b: [String], _ spec: String) throws -> PairScore { do {
        let sp = try DoitsuCore.parseSpec(spec, ["fields"])
        let (s, per) = DoitsuCore.score(try DoitsuCore.normRow(a, sp.fields), try DoitsuCore.normRow(b, sp.fields), sp.fields)
        return PairScore(score: s, fields: zip(sp.fields, per).map { (column: $0.col, points: $1) })
        } catch let lookError {
            throw lookAt(lookError, DoitsuErrorCodes.LOOK_SCORE_PAIR, [a, b, spec])
        }
    }
}
