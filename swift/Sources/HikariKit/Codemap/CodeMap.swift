// コード変換表（codemap.map.*）。旧コード → 新コードの表の検査・当てはめ。

public enum CodeMap {
    private typealias M = Mg

    private static func reason(_ c: Int) -> String {
        switch c {
        case 1: return "旧コードが空です"
        case 2: return "新コードが空です"
        case 3: return "同じ行が重複しています"
        case 4: return "同じ旧コードに別の新コードがあります（1対多）"
        case 5: return "旧コードと新コードが同じです"
        case 6: return "循環しています"
        case 7: return "連鎖しています（新コードがさらに別のコードに変わります）"
        default: return ""
        }
    }

    private struct Opts {
        var missing = 0, dup = 0, fold = 0, header = 0, blank = 0, unmatched = 0
        var def = ""
    }

    private static func mapOpts(_ options: String, _ allowed: [String]) throws -> Opts {
        let o = try M.parseOpts(options, allowed)
        var r = Opts()
        r.missing = try M.optInt(o, "missing", 0, 3, 0)
        r.dup = try M.optInt(o, "dup", 0, 2, 0)
        r.fold = try M.optInt(o, "fold", 0, 7, 0)
        r.header = try M.optInt(o, "header", 0, 1, 0)
        r.blank = try M.optInt(o, "blank", 0, 1, 0)
        r.unmatched = try M.optInt(o, "unmatched", 0, 2, 0)
        let def = o.get("default")
        if r.missing == 3 && def == nil { throw BizError.invalid(at: "default", "", errorCode: CodemapErrorCodes.missingDefault) }
        r.def = def ?? ""
        return r
    }

    private struct Entry {
        var i: Int
        var old: String
        var new: String
    }

    private static func loadMap(_ table: [[String]], _ header: Int, _ label: String) throws -> [Entry] {
        try M.checkTable(table)
        var out: [Entry] = []
        for (idx, r) in table.enumerated() {
            let i = idx + 1
            if header == 1 && i == 1 { continue }
            if r.count < 2 { throw BizError.invalid(at: "\(label):\(i)", "", errorCode: CodemapErrorCodes.shortMapRow) }
            out.append(Entry(i: i, old: r[0], new: r[1]))
        }
        return out
    }

    private static func fk(_ s: String, _ fold: Int) -> Key { key(M.foldKey(s, fold)) }

    private static func index(_ entries: [Entry], _ fold: Int) -> [Key: [String]] {
        var idx: [Key: [String]] = [:]
        for e in entries { idx[fk(e.old, fold), default: []].append(e.new) }
        return idx
    }

    private static func uniq(_ xs: [String]) -> Int { Set(xs.map { key($0) }).count }

    private static func lookup(_ code: String, _ idx: [Key: [String]], _ o: Opts) throws -> String {
        if o.blank == 1 && M.strip(cps(code)).isEmpty { return code }
        guard let news = idx[fk(code, o.fold)] else {
            switch o.missing {
            case 0: throw BizError.invalid("不正な値です", errorCode: CodemapErrorCodes.codeNotFound)
            case 1: return code
            case 2: return ""
            default: return o.def
            }
        }
        if uniq(news) > 1 {
            if o.dup == 0 { throw BizError.invalid("不正な値です", errorCode: CodemapErrorCodes.conflictingMapping) }
            if o.dup == 1 { return news[0] }
            return news[news.count - 1]
        }
        return news[0]
    }

    private struct Edge {
        var a: Key
        var b: Key
    }

    private static func isBlank(_ s: String) -> Bool { M.strip(cps(s)).isEmpty }

    private static func graph(_ entries: [Entry], _ fold: Int) -> [Edge] {
        var out: [Edge] = []
        for e in entries {
            let a = fk(e.old, fold), b = fk(e.new, fold)
            if !isBlank(e.old) && !isBlank(e.new) && a != b { out.append(Edge(a: a, b: b)) }
        }
        return out
    }

    /// 強連結成分（Tarjan。再帰を使わない）→ (ノード → 成分の番号, 成分の大きさ, 成分に入れた順)
    private static func scc(_ edges: [Edge]) -> ([Key: Int], [Int: Int], [Key]) {
        var adj: [Key: [Key]] = [:]
        for e in edges {
            adj[e.a, default: []].append(e.b)
            if adj[e.b] == nil { adj[e.b] = [] }
        }
        var index: [Key: Int] = [:]
        var low: [Key: Int] = [:]
        var onst = Set<Key>()
        var comp: [Key: Int] = [:]
        var stack: [Key] = []
        var counter = 0, ncomp = 0
        var sizes: [Int: Int] = [:]
        var order: [Key] = []
        for root in adj.keys.sorted(by: keyLess) {
            if index[root] != nil { continue }
            var work: [(Key, Int)] = [(root, 0)]
            index[root] = counter
            low[root] = counter
            counter += 1
            stack.append(root)
            onst.insert(root)
            while let (v, pi) = work.last {
                let nbrs = adj[v] ?? []
                if pi < nbrs.count {
                    work[work.count - 1] = (v, pi + 1)
                    let w = nbrs[pi]
                    if index[w] == nil {
                        index[w] = counter
                        low[w] = counter
                        counter += 1
                        stack.append(w)
                        onst.insert(w)
                        work.append((w, 0))
                    } else if onst.contains(w), let iw = index[w], iw < low[v]! {
                        low[v] = iw
                    }
                } else {
                    work.removeLast()
                    if let (u, _) = work.last, low[v]! < low[u]! { low[u] = low[v]! }
                    if low[v]! == index[v]! {
                        var n = 0
                        while true {
                            let w = stack.removeLast()
                            onst.remove(w)
                            comp[w] = ncomp
                            order.append(w)
                            n += 1
                            if w == v { break }
                        }
                        sizes[ncomp] = n
                        ncomp += 1
                    }
                }
            }
        }
        return (comp, sizes, order)
    }

    public static func normalizeKey(_ code: String, _ fold: Int) throws -> String { do {
        if fold < 0 || fold > 7 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        return M.foldKey(code, fold)
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_NORMALIZE_KEY, [code, fold])
        }
    }

    private static let applyAllowed = ["missing", "default", "dup", "fold", "header", "blank"]

    public static func apply(_ code: String, _ mp: [[String]], _ options: String) throws -> String { do {
        let o = try mapOpts(options, applyAllowed)
        return try lookup(code, index(try loadMap(mp, o.header, "map"), o.fold), o)
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_APPLY, [code, mp, options])
        }
    }

    public static func applyAll(_ codes: [String], _ mp: [[String]], _ options: String) throws -> [String] { do {
        let o = try mapOpts(options, applyAllowed)
        if codes.count > M.maxList { throw BizError.range(errorCode: CodemapErrorCodes.listTooLong) }
        let idx = index(try loadMap(mp, o.header, "map"), o.fold)
        var out: [String] = []
        for (i, c) in codes.enumerated() {
            do { out.append(try lookup(c, idx, o)) } catch { throw M.at(error, String(i + 1)) }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_APPLY_ALL, [codes, mp, options])
        }
    }

    public static func applyColumn(_ table: [[String]], _ col: Int, _ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, applyAllowed)
        _ = try M.needCol(col)
        let idx = index(try loadMap(mp, 0, "map"), o.fold)
        try M.checkTable(table)
        var out: [[String]] = []
        for (ri0, src) in table.enumerated() {
            let ri = ri0 + 1
            var row = src
            if !(o.header == 1 && ri == 1) {
                let v: String
                do { v = try lookup(M.cell(row, col), idx, o) } catch { throw M.at(error, "\(ri):\(col)") }
                while row.count < col { row.append("") }
                row[col - 1] = v
            }
            out.append(row)
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_APPLY_COLUMN, [table, col, mp, options])
        }
    }

    private struct Problem {
        var i: Int
        var c: Int
        var old: String
        var new: String
    }

    private struct Pair: Hashable {
        var a: Key
        var b: Key
    }

    public static func check(_ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["fold", "header"])
        let ent = try loadMap(mp, o.header, "map")
        let fold = o.fold
        var problems: [Problem] = []
        var seen = Set<Pair>()
        var newsOf: [Key: Set<Key>] = [:]
        for e in ent { newsOf[fk(e.old, fold), default: []].insert(fk(e.new, fold)) }
        let edges = graph(ent, fold)
        let (comp, sizes, _) = scc(edges)
        let outgoing = Set(edges.map { $0.a })
        for e in ent {
            let ko = fk(e.old, fold), kn = fk(e.new, fold)
            let blankO = isBlank(e.old), blankN = isBlank(e.new)
            func push(_ c: Int) { problems.append(Problem(i: e.i, c: c, old: e.old, new: e.new)) }
            if blankO { push(1) }
            if blankN { push(2) }
            if !blankO {
                if !seen.insert(Pair(a: ko, b: kn)).inserted { push(3) }
                if (newsOf[ko]?.count ?? 0) > 1 { push(4) }
            }
            if !blankO && !blankN && ko == kn { push(5) }
            if !blankO && !blankN && ko != kn {
                let cko = comp[ko], ckn = comp[kn]
                if let c = cko, (sizes[c] ?? 0) >= 2, cko == ckn {
                    push(6)
                } else if outgoing.contains(kn) {
                    push(7)
                }
            }
        }
        problems = problems.enumerated().sorted { a, b in
            (a.element.i, a.element.c, a.offset) < (b.element.i, b.element.c, b.offset)
        }.map { $0.element }
        return problems.map { [String($0.i), $0.old, $0.new, String($0.c), reason($0.c)] }
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_CHECK, [mp, options])
        }
    }

    public static func findCycles(_ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["fold", "header"])
        let edges = graph(try loadMap(mp, o.header, "map"), o.fold)
        let (comp, sizes, order) = scc(edges)
        var groups: [Int: [Key]] = [:]
        for node in order {
            let c = comp[node]!
            if sizes[c]! >= 2 { groups[c, default: []].append(node) }
        }
        var ordered = groups.keys.sorted().map { groups[$0]! }
        for i in 0..<ordered.count { ordered[i].sort(by: keyLess) }
        ordered.sort { keyLess($0[0], $1[0]) }
        var out: [[String]] = []
        for (n, mem) in ordered.enumerated() {
            for x in mem { out.append([String(n + 1), keyStr(x)]) }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_FIND_CYCLES, [mp, options])
        }
    }

    public static func manyToOne(_ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["fold", "header"])
        var byNew: [Key: Set<Key>] = [:]
        for e in try loadMap(mp, o.header, "map") { byNew[key(e.new), default: []].insert(fk(e.old, o.fold)) }
        var out: [[String]] = []
        for n in byNew.keys.sorted(by: keyLess) {
            let olds = byNew[n]!
            if olds.count >= 2 { for old in olds.sorted(by: keyLess) { out.append([keyStr(n), keyStr(old)]) } }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_MANY_TO_ONE, [mp, options])
        }
    }

    public static func oneToMany(_ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["fold", "header"])
        var byOld: [Key: Set<Key>] = [:]
        for e in try loadMap(mp, o.header, "map") { byOld[fk(e.old, o.fold), default: []].insert(key(e.new)) }
        var out: [[String]] = []
        for k in byOld.keys.sorted(by: keyLess) {
            let news = byOld[k]!
            if news.count >= 2 { for n in news.sorted(by: keyLess) { out.append([keyStr(k), keyStr(n)]) } }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_ONE_TO_MANY, [mp, options])
        }
    }

    public static func invert(_ mp: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["dup", "header"])
        var order: [String] = []
        var olds: [Key: [String]] = [:]
        for e in try loadMap(mp, o.header, "map") {
            if isBlank(e.old) || isBlank(e.new) { throw BizError.invalid(at: "map:\(e.i)", "", errorCode: CodemapErrorCodes.blankCodeInMap) }
            let k = key(e.new)
            if olds[k] == nil {
                olds[k] = []
                order.append(e.new)
            }
            if !olds[k]!.contains(where: { same($0, e.old) }) {
                olds[k]!.append(e.old)
                if olds[k]!.count > 1 && o.dup == 0 { throw BizError.invalid(at: "map:\(e.i)", "", errorCode: CodemapErrorCodes.conflictingMapping) }
            }
        }
        var out: [[String]] = []
        for n in order {
            let l = olds[key(n)]!
            out.append([n, o.dup == 2 ? l[l.count - 1] : l[0]])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_INVERT, [mp, options])
        }
    }

    public static func unmapped(_ codes: [String], _ mp: [[String]], _ options: String) throws -> [String] { do {
        let o = try mapOpts(options, ["fold", "header"])
        if codes.count > M.maxList { throw BizError.range(errorCode: CodemapErrorCodes.listTooLong) }
        let keys = Set(try loadMap(mp, o.header, "map").map { fk($0.old, o.fold) })
        var out: [String] = []
        var seen = Set<Key>()
        for c in codes {
            let k = fk(c, o.fold)
            if !keys.contains(k) && seen.insert(k).inserted { out.append(keyStr(k)) }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_UNMAPPED, [codes, mp, options])
        }
    }

    public static func unused(_ codes: [String], _ mp: [[String]], _ options: String) throws -> [String] { do {
        let o = try mapOpts(options, ["fold", "header"])
        if codes.count > M.maxList { throw BizError.range(errorCode: CodemapErrorCodes.listTooLong) }
        let used = Set(codes.map { fk($0, o.fold) })
        var out: [String] = []
        var seen = Set<Key>()
        for e in try loadMap(mp, o.header, "map") {
            let k = fk(e.old, o.fold)
            if !used.contains(k) && seen.insert(k).inserted { out.append(keyStr(k)) }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_UNUSED, [codes, mp, options])
        }
    }

    public static func compose(_ a: [[String]], _ b: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try mapOpts(options, ["unmatched", "dup", "fold"])
        let idx = index(try loadMap(b, 0, "b"), o.fold)
        var out: [[String]] = []
        for e in try loadMap(a, 0, "a") {
            guard let news = idx[fk(e.new, o.fold)] else {
                switch o.unmatched {
                case 0: continue
                case 1: out.append([e.old, e.new])
                default: throw BizError.invalid(at: "a:\(e.i)", "", errorCode: CodemapErrorCodes.unmatchedMiddle)
                }
                continue
            }
            if uniq(news) > 1 {
                if o.dup == 0 { throw BizError.invalid(at: "a:\(e.i)", "", errorCode: CodemapErrorCodes.conflictingMapping) }
                out.append([e.old, o.dup == 1 ? news[0] : news[news.count - 1]])
            } else {
                out.append([e.old, news[0]])
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, CodemapErrorCodes.LOOK_MAP_COMPOSE, [a, b, options])
        }
    }
}
