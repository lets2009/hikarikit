// 差分の抽出（delta.diff.*）。更新前・更新後の 2 つの表を、キーの列で突き合わせる。

public enum DeltaDiff {
    private typealias M = Mg

    private struct DSpec {
        var key: [Int]
        var cols: [Int]?
        var header: Int
        var dupkey: Int
        var trim: Int
        var num: [Int]
    }

    private static func deltaSpec(_ text: String) throws -> DSpec {
        let o = try M.parseOpts(text, ["key", "cols", "header", "dupkey", "trim", "num"], ["key"])
        let key = try M.parseCols(o.get("key") ?? "", "key", 20)
        let cols = try M.optCols(o, "cols", M.maxCols)
        if let cs = cols, cs.contains(where: { key.contains($0) }) { throw BizError.invalid(at: "cols", "", errorCode: DeltaErrorCodes.colsOverlapKey) }
        let num = try M.optCols(o, "num", M.maxCols) ?? []
        return DSpec(key: key, cols: cols, header: try M.optInt(o, "header", 0, 1, 0), dupkey: try M.optInt(o, "dupkey", 0, 2, 0),
                     trim: try M.optInt(o, "trim", 0, 1, 0), num: num)
    }

    private struct Keyed {
        var k: [Key]
        var row: [String]
    }

    private static func loadKeyed(_ table: [[String]], _ s: DSpec, _ label: String) throws -> [Keyed] {
        try M.checkTable(table)
        var items: [(k: [Key], i: Int, row: [String])] = []
        items.reserveCapacity(table.count)
        for (idx, r) in table.enumerated() {
            let i = idx + 1
            if s.header == 1 && i == 1 { continue }
            let k: [Key] = s.key.map { c in
                let v = M.cell(r, c)
                return key(s.trim == 1 ? M.strip(v) : v)
            }
            items.append((k, i, r))
        }
        items.sort { a, b in keysLess(a.k, b.k) || (!keysLess(b.k, a.k) && a.i < b.i) }
        var out: [Keyed] = []
        var dups: [Int] = []
        for it in items {
            if let l = out.last, l.k == it.k {
                dups.append(it.i)
                if s.dupkey == 2 { out[out.count - 1] = Keyed(k: it.k, row: it.row) }
                continue
            }
            out.append(Keyed(k: it.k, row: it.row))
        }
        if !dups.isEmpty && s.dupkey == 0 {
            throw BizError.invalid(at: "\(label):\(dups.min() ?? 0)", "", errorCode: DeltaErrorCodes.duplicateKey)
        }
        return out
    }

    private static func cellsEqual(_ a0: String, _ b0: String, _ trim: Bool, _ numeric: Bool) -> Bool {
        let a = trim ? M.strip(a0) : a0
        let b = trim ? M.strip(b0) : b0
        if numeric {
            if a.isEmpty && b.isEmpty { return true }
            if let x = try? M.readNumber(a, 0), let y = try? M.readNumber(b, 0) { return M.decCmp(x, y) == 0 }
            return same(a, b)
        }
        return same(a, b)
    }

    private struct Event {
        var kind: Character
        var ra: [String]
        var rb: [String]
        var hasB: Bool
        var ch: [Int]
    }

    private static func compute(_ before: [[String]], _ after: [[String]], _ specText: String) throws -> ([Event], [Int]) {
        let s = try deltaSpec(specText)
        let a = try loadKeyed(before, s, "before")
        let b = try loadKeyed(after, s, "after")
        let w = max(M.width(before), M.width(after))
        let cmpCols: [Int] = s.cols ?? (w >= 1 ? Array(1...w) : []).filter { !s.key.contains($0) }
        var events: [Event] = []
        var i = 0, j = 0
        while i < a.count || j < b.count {
            if j >= b.count || (i < a.count && keysLess(a[i].k, b[j].k)) {
                events.append(Event(kind: "D", ra: a[i].row, rb: [], hasB: false, ch: []))
                i += 1
            } else if i >= a.count || keysLess(b[j].k, a[i].k) {
                events.append(Event(kind: "A", ra: [], rb: b[j].row, hasB: true, ch: []))
                j += 1
            } else {
                let ra = a[i].row, rb = b[j].row
                let ch = cmpCols.filter { !cellsEqual(M.cell(ra, $0), M.cell(rb, $0), s.trim == 1, s.num.contains($0)) }
                events.append(Event(kind: ch.isEmpty ? "U" : "C", ra: ra, rb: rb, hasB: true, ch: ch))
                i += 1
                j += 1
            }
        }
        return (events, s.key)
    }

    public static func diff(_ before: [[String]], _ after: [[String]], _ specText: String) throws -> [[String]] { do {
        let (events, keyCols) = try compute(before, after, specText)
        var out: [[String]] = []
        for e in events {
            let src = e.hasB ? e.rb : e.ra
            let keycells = keyCols.map { M.cell(src, $0) }
            switch e.kind {
            case "A", "D": out.append([String(e.kind), "0", "", ""] + keycells)
            case "C":
                for c in e.ch { out.append(["C", String(c), M.cell(e.ra, c), M.cell(e.rb, c)] + keycells) }
            default: break
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_DIFF, [before, after, specText])
        }
    }

    private static func rowsOf(_ before: [[String]], _ after: [[String]], _ specText: String, _ kind: Character, _ useAfter: Bool) throws -> [[String]] {
        let (events, _) = try compute(before, after, specText)
        return events.filter { $0.kind == kind }.map { useAfter ? $0.rb : $0.ra }
    }

    public static func added(_ b: [[String]], _ a: [[String]], _ s: String) throws -> [[String]] { do { return try rowsOf(b, a, s, "A", true)
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_ADDED, [b, a, s])
        }
    }
    public static func deleted(_ b: [[String]], _ a: [[String]], _ s: String) throws -> [[String]] { do { return try rowsOf(b, a, s, "D", false)
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_DELETED, [b, a, s])
        }
    }
    public static func changedRows(_ b: [[String]], _ a: [[String]], _ s: String) throws -> [[String]] { do { return try rowsOf(b, a, s, "C", true)
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_CHANGED_ROWS, [b, a, s])
        }
    }

    public static func summary(_ before: [[String]], _ after: [[String]], _ specText: String) throws -> [Int] { do {
        let (events, _) = try compute(before, after, specText)
        func count(_ k: Character) -> Int { events.filter { $0.kind == k }.count }
        return [count("A"), count("C"), count("D"), count("U")]
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_SUMMARY, [before, after, specText])
        }
    }

    public static func changedColumns(_ before: [[String]], _ after: [[String]], _ specText: String) throws -> [[String]] { do {
        let (events, _) = try compute(before, after, specText)
        var cnt: [Int: Int] = [:]
        for e in events { for c in e.ch { cnt[c, default: 0] += 1 } }
        return cnt.keys.sorted().map { [String($0), String(cnt[$0]!)] }
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_CHANGED_COLUMNS, [before, after, specText])
        }
    }

    public static func isSame(_ before: [[String]], _ after: [[String]], _ specText: String) throws -> Bool { do {
        let (events, _) = try compute(before, after, specText)
        return events.allSatisfy { $0.kind == "U" }
        } catch let lookError {
            throw lookAt(lookError, DeltaErrorCodes.LOOK_DIFF_IS_SAME, [before, after, specText])
        }
    }
}
