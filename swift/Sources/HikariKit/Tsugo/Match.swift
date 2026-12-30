/// 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。
public enum Match {
    private static let kinds = ["text", "amount", "date", "number"]
    private static let statuses = ["MATCH", "DIFF", "LEFT", "RIGHT", "BAD"]

    private struct Cmp {
        let left: Int
        let right: Int
        let kind: String
        let tol: Int
    }

    private struct Spec {
        var keys: [(Int, Int)] = []
        var cmps: [Cmp] = []
        var norm = 0
        var best = false
    }

    private static func bad(_ msg: String, errorCode: String) -> HikariKitTsugoError { HikariKitTsugoError(msg, errorCode: errorCode) }

    /// Unicode スカラーで比べる（Swift の String の == は正規化の違いを同一視するため）
    private static func eq(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

    /// Unicode スカラーで区切る（Character では "\r\n" が 1 つになるため）
    private static func split(_ s: String, _ sep: Unicode.Scalar) -> [String] {
        var out: [String] = []
        var cur = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            if c == sep {
                out.append(String(cur))
                cur = String.UnicodeScalarView()
            } else {
                cur.append(c)
            }
        }
        out.append(String(cur))
        return out
    }

    private static func isDigit(_ c: Unicode.Scalar) -> Bool { c.value >= 0x30 && c.value <= 0x39 }

    /// `[1-9][0-9]{0,maxExtra}`
    private static func positive(_ s: String, _ maxExtra: Int) -> Int? {
        let u = Array(s.unicodeScalars)
        if u.isEmpty || u.count > maxExtra + 1 || u[0].value < 0x31 || !u.allSatisfy(isDigit) { return nil }
        return Int(String(String.UnicodeScalarView(u)))
    }

    /// `0|[1-9][0-9]{0,maxExtra}`
    private static func nonNegative(_ s: String, _ maxExtra: Int) -> Int? {
        let u = Array(s.unicodeScalars)
        if u.count == 1 && u[0].value == 0x30 { return 0 }
        return positive(s, maxExtra)
    }

    private static func colsPair(_ a: String, _ b: String) -> (Int, Int)? {
        guard let x = positive(a, 8), let y = positive(b, 8) else { return nil }
        return (x, y)
    }

    private static func parseSpec(_ spec: String) throws -> Spec {
        var seen: [[UInt32]: String] = [:]
        for part in split(spec, ";") {
            let u = Array(part.unicodeScalars)
            guard let i = u.firstIndex(of: "=") else { throw bad("spec は 名前=値 を ; でつなぐ", errorCode: TsugoErrorCodes.specSyntax) }
            let name = String(String.UnicodeScalarView(u[..<i]))
            let value = String(String.UnicodeScalarView(u[(i + 1)...]))
            let nameKey = name.unicodeScalars.map { $0.value }
            let ok = ["key", "cmp", "norm", "match"].contains { eq($0, name) }
            if !ok || seen[nameKey] != nil { throw bad("spec の名前が不正です: \(name)", errorCode: TsugoErrorCodes.badSpecName) }
            seen[nameKey] = value
        }
        func get(_ n: String) -> String? { seen[n.unicodeScalars.map { $0.value }] }
        guard let keyText = get("key") else { throw bad("spec に key がありません", errorCode: TsugoErrorCodes.missingKey) }
        var s = Spec()
        for x in split(keyText, ",") {
            let f = split(x, ":")
            guard f.count == 2, let p = colsPair(f[0], f[1]) else { throw bad("key の列の組が不正です", errorCode: TsugoErrorCodes.badKey) }
            s.keys.append(p)
        }
        if let cmpText = get("cmp") {
            for x in split(cmpText, ",") {
                let f = split(x, ":")
                guard f.count == 4, kinds.contains(where: { eq($0, f[2]) }),
                      let tol = nonNegative(f[3], 17) else { throw bad("cmp の項目が不正です", errorCode: TsugoErrorCodes.badCmp) }
                guard let p = colsPair(f[0], f[1]) else { throw bad("cmp の列の組が不正です", errorCode: TsugoErrorCodes.badCmp) }
                if (eq(f[2], "text") || eq(f[2], "number")) && tol != 0 { throw bad("text・number の許容は 0", errorCode: TsugoErrorCodes.badCmp) }
                s.cmps.append(Cmp(left: p.0, right: p.1, kind: f[2], tol: tol))
            }
        }
        if let v = get("norm") {
            guard let n = nonNegative(v, 2), n <= 255 else { throw bad("norm は 0〜255", errorCode: TsugoErrorCodes.badNorm) }
            s.norm = n
        }
        let m = get("match") ?? "order"
        if eq(m, "best") {
            s.best = true
        } else if !eq(m, "order") {
            throw bad("match は order か best", errorCode: TsugoErrorCodes.badMatchMode)
        }
        return s
    }

    /// 整数（`-?` と ASCII の数字 1〜18 桁）に読めればその値
    private static func readInt(_ s: String) -> Int? {
        var u = Array(s.unicodeScalars)
        var neg = false
        if u.first?.value == 0x2D {
            neg = true
            u.removeFirst()
        }
        if u.isEmpty || u.count > 18 || !u.allSatisfy(isDigit) { return nil }
        let v = Int(String(String.UnicodeScalarView(u)))!
        return neg ? -v : v
    }

    /// 暦の日付 → 通し日数
    private static func daysFromCivil(_ y0: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? y0 - 1 : y0
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /// YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数
    private static func readDate(_ s: String) -> Int? {
        let u = Array(s.unicodeScalars)
        if u.count != 10 || u[4].value != 0x2D || u[7].value != 0x2D { return nil }
        for (i, c) in u.enumerated() where i != 4 && i != 7 && !isDigit(c) { return nil }
        func num(_ a: Int, _ b: Int) -> Int { u[a..<b].reduce(0) { $0 * 10 + Int($1.value - 0x30) } }
        let y = num(0, 4), mo = num(5, 7), d = num(8, 10)
        if y < 1 || mo < 1 || mo > 12 { return nil }
        let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
        let dim = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        if d < 1 || d > dim[mo - 1] { return nil }
        return daysFromCivil(y, mo, d)
    }

    private static func cell(_ row: [String], _ c: Int) -> String { c <= row.count ? row[c - 1] : "" }

    private static func nz(_ s: String, _ norm: Int) throws -> String {
        norm != 0 ? try Nayose.normalizeText(s, flags: norm) : s
    }

    private static func keyOf(_ row: [String], _ sp: Spec, _ side: Int) throws -> [[UInt32]]? {
        var v: [[UInt32]] = []
        for k in sp.keys {
            let c = try nz(cell(row, side == 0 ? k.0 : k.1), sp.norm)
            if c.isEmpty { return nil }
            v.append(c.unicodeScalars.map { $0.value })
        }
        return v
    }

    private struct Eval {
        let status: String
        let cols: [Int]
        let cost: Int
        let left: Int
        let right: Int
    }

    private static func evaluate(_ lrow: [String], _ rrow: [String], _ sp: Spec, _ li: Int, _ ri: Int) throws -> Eval {
        var badCols: [Int] = []
        var diff: [Int] = []
        var n = 0
        for c in sp.cmps {
            n += 1
            let a = cell(lrow, c.left)
            let b = cell(rrow, c.right)
            if eq(c.kind, "text") {
                if !eq(try nz(a, sp.norm), try nz(b, sp.norm)) { diff.append(n) }
                continue
            }
            let x: Int?
            let y: Int?
            if eq(c.kind, "date") {
                x = readDate(a)
                y = readDate(b)
            } else {
                x = readInt(a)
                y = readInt(b)
            }
            if let x = x, let y = y {
                if abs(x - y) > c.tol { diff.append(n) }
            } else {
                badCols.append(n)
            }
        }
        if !badCols.isEmpty { return Eval(status: "BAD", cols: badCols, cost: badCols.count + diff.count, left: li, right: ri) }
        if !diff.isEmpty { return Eval(status: "DIFF", cols: diff, cost: diff.count, left: li, right: ri) }
        return Eval(status: "MATCH", cols: [], cost: 0, left: li, right: ri)
    }

    /// left・right（文字列の表）を spec に従って突き合わせる。spec が不正、列の番号が表の幅を超えるときは HikariKitTsugoError。
    public static func reconcile(_ left: [[String]], _ right: [[String]], _ spec: String) throws -> [MatchRow] { do {
        let sp = try parseSpec(spec)
        for side in 0..<2 {
            let tbl = side == 0 ? left : right
            if tbl.isEmpty { continue }
            let width = tbl.map { $0.count }.max() ?? 0
            for k in sp.keys where (side == 0 ? k.0 : k.1) > width { throw bad("列の番号が表の幅を超えています", errorCode: TsugoErrorCodes.columnBeyondWidth) }
            for c in sp.cmps where (side == 0 ? c.left : c.right) > width { throw bad("列の番号が表の幅を超えています", errorCode: TsugoErrorCodes.columnBeyondWidth) }
        }
        var lkeys: [[[UInt32]]?] = []
        var rkeys: [[[UInt32]]?] = []
        var lby: [[[UInt32]]: [Int]] = [:]
        var rby: [[[UInt32]]: [Int]] = [:]
        for (i, row) in left.enumerated() {
            let k = try keyOf(row, sp, 0)
            lkeys.append(k)
            if let k = k { lby[k, default: []].append(i + 1) }
        }
        for (j, row) in right.enumerated() {
            let k = try keyOf(row, sp, 1)
            rkeys.append(k)
            if let k = k { rby[k, default: []].append(j + 1) }
        }
        var pairs: [Int: Eval] = [:]
        var usedRight = Set<Int>()
        for (key, ls) in lby {
            guard let rs = rby[key] else { continue }
            var chosen: [Eval] = []
            if !sp.best {
                for t in 0..<min(ls.count, rs.count) {
                    chosen.append(try evaluate(left[ls[t] - 1], right[rs[t] - 1], sp, ls[t], rs[t]))
                }
            } else {
                var all: [Eval] = []
                for l in ls {
                    for r in rs { all.append(try evaluate(left[l - 1], right[r - 1], sp, l, r)) }
                }
                all.sort { a, b in
                    if a.cost != b.cost { return a.cost < b.cost }
                    if a.left != b.left { return a.left < b.left }
                    return a.right < b.right
                }
                var ul = Set<Int>()
                var ur = Set<Int>()
                for ev in all where !ul.contains(ev.left) && !ur.contains(ev.right) {
                    ul.insert(ev.left)
                    ur.insert(ev.right)
                    chosen.append(ev)
                }
            }
            for ev in chosen {
                pairs[ev.left] = ev
                usedRight.insert(ev.right)
            }
        }
        var out: [MatchRow] = []
        for i in 0..<left.count {
            if lkeys[i] == nil {
                out.append(MatchRow(status: "BAD", leftIndex: i + 1, rightIndex: 0, columns: ""))
            } else if let ev = pairs[i + 1] {
                out.append(MatchRow(status: ev.status, leftIndex: i + 1, rightIndex: ev.right,
                                    columns: ev.cols.map { String($0) }.joined(separator: ",")))
            } else {
                out.append(MatchRow(status: "LEFT", leftIndex: i + 1, rightIndex: 0, columns: ""))
            }
        }
        for j in 0..<right.count {
            if rkeys[j] == nil {
                out.append(MatchRow(status: "BAD", leftIndex: 0, rightIndex: j + 1, columns: ""))
            } else if !usedRight.contains(j + 1) {
                out.append(MatchRow(status: "RIGHT", leftIndex: 0, rightIndex: j + 1, columns: ""))
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, TsugoErrorCodes.LOOK_MATCH_RECONCILE, [left, right, spec])
        }
    }

    /// 結果を数えて `MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数` にする。知らない状態があるときは HikariKitTsugoError。
    public static func summary(_ result: [MatchRow]) throws -> String { do {
        var counts = [Int](repeating: 0, count: statuses.count)
        for r in result {
            guard let i = statuses.firstIndex(where: { eq($0, r.status) }) else {
                throw bad("状態が不正です: \(r.status)", errorCode: TsugoErrorCodes.badStatus)
            }
            counts[i] += 1
        }
        return zip(statuses, counts).map { "\($0) \($1)" }.joined(separator: "|")
        } catch let lookError {
            throw lookAt(lookError, TsugoErrorCodes.LOOK_MATCH_SUMMARY, [result])
        }
    }
}
