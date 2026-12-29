// tree.tree: 親子の表。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。再帰は使わない。

public enum Tree {
    /// dfs_order の番号の長さの合計の上限
    private static let outlineChars = 10_000_000

    /// (番号, 深さ（根が 1）, 番号 '1.2.3'（nums のとき）) を深さ優先（先に親）で返す
    private static func preorder(_ t: LoadedTree, _ sort: Int = 0, _ nums: Bool = false) throws -> [(Int, Int, String?)] {
        let roots: [Int]
        let kids: [[Int]]
        if sort == 0 {
            roots = t.roots
            kids = t.kids
        } else {
            roots = t.sortedByName(t.roots)
            kids = t.kids.map { t.sortedByName($0) }
        }
        var out: [(Int, Int, String?)] = []
        var stack: [(Int, Int, String?)] = []
        var used = 0
        var i = roots.count - 1
        while i >= 0 {
            stack.append((roots[i], 1, nums ? String(i + 1) : nil))
            i -= 1
        }
        while let (k, dep, num) = stack.popLast() {
            out.append((k, dep, num))
            let ch = kids[k]
            var j = ch.count - 1
            while j >= 0 {
                var nn: String? = nil
                if nums {
                    nn = num! + "." + String(j + 1)
                    used += nn!.utf8.count
                    if used > outlineChars { throw BizError.range("番号が長すぎます", errorCode: TreeErrorCodes.outlineTooLong) }
                }
                stack.append((ch[j], dep + 1, nn))
                j -= 1
            }
        }
        return out
    }

    private static func need(_ t: LoadedTree, _ k: String) throws -> Int {
        guard let i = t.index[cps(k)] else { throw BizError.invalid("表に無い id です", errorCode: TreeErrorCodes.unknownId) }
        return i
    }

    private static func load(_ table: [[String]]) throws -> LoadedTree {
        try LoadedTree(try Bz.needRows(table))
    }

    /// k の子孫（k を含まない）を深さ優先で
    private static func descend(_ t: LoadedTree, _ k: Int) -> [Int] {
        var out: [Int] = []
        var stack = Array(t.kids[k].reversed())
        while let u = stack.popLast() {
            out.append(u)
            stack.append(contentsOf: t.kids[u].reversed())
        }
        return out
    }

    private static func up(_ t: LoadedTree, _ k: Int) -> [Int] {
        var out: [Int] = []
        var p = t.par[k]
        while p >= 0 {
            out.append(p)
            p = t.par[p]
        }
        return out
    }

    private static func need01(_ v: Int) throws -> Int {
        if v < 0 || v > 1 { throw BizError.invalid("0 か 1 です", errorCode: ComErrorCodes.badEnum) }
        return v
    }

    public static func check(_ table: [[String]]) throws -> [[String]] { do {
        let t = try LoadedTree(try Bz.needRows(table), tolerant: true)
        var out: [[String]] = []
        for i in 0..<t.ids.count {
            if let c = t.dups[i] { out.append(["DUPLICATE", t.ids[i], String(c)]) }
        }
        for i in t.orphans { out.append(["ORPHAN", t.ids[i], t.rawpar[i]]) }
        for i in 0..<t.ids.count where t.cyc.contains(i) { out.append(["CYCLE", t.ids[i], ""]) }
        return out
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_CHECK, [table])
        }
    }

    public static func hasCycle(_ table: [[String]]) throws -> Bool { do {
        return !(try LoadedTree(try Bz.needRows(table), tolerant: true)).cyc.isEmpty
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_HAS_CYCLE, [table])
        }
    }

    public static func cycleMembers(_ table: [[String]]) throws -> [String] { do {
        let t = try LoadedTree(try Bz.needRows(table), tolerant: true)
        return (0..<t.ids.count).filter { t.cyc.contains($0) }.map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_CYCLE_MEMBERS, [table])
        }
    }

    public static func roots(_ table: [[String]]) throws -> [String] { do {
        let t = try load(table)
        return t.roots.map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_ROOTS, [table])
        }
    }

    public static func orphans(_ table: [[String]]) throws -> [String] { do {
        let t = try load(table)
        return t.orphans.map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_ORPHANS, [table])
        }
    }

    public static func children(_ table: [[String]], _ id: String) throws -> [String] { do {
        let t = try load(table)
        let i = try need(t, id)
        return t.kids[i].map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_CHILDREN, [table, id])
        }
    }

    public static func descendants(_ table: [[String]], _ id: String, _ includeSelf: Bool) throws -> [String] { do {
        let t = try load(table)
        let i = try need(t, id)
        return ((includeSelf ? [i] : []) + descend(t, i)).map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_DESCENDANTS, [table, id, includeSelf])
        }
    }

    public static func ancestors(_ table: [[String]], _ id: String) throws -> [String] { do {
        let t = try load(table)
        let i = try need(t, id)
        return up(t, i).map { t.ids[$0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_ANCESTORS, [table, id])
        }
    }

    public static func path(_ table: [[String]], _ id: String, _ sep: String) throws -> String { do {
        let t = try load(table)
        let i = try need(t, id)
        func label(_ k: Int) -> String {
            let r = t.row[k]
            return r.count >= 3 && !r[2].isEmpty ? r[2] : t.ids[k]
        }
        let chain = ([i] + up(t, i)).reversed()
        return chain.map(label).joined(separator: sep)
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_PATH, [table, id, sep])
        }
    }

    public static func depth(_ table: [[String]], _ id: String, _ base: Int) throws -> Int { do {
        let t = try load(table)
        let b = try need01(base)
        let i = try need(t, id)
        return up(t, i).count + b
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_DEPTH, [table, id, base])
        }
    }

    public static func isLeaf(_ table: [[String]], _ id: String) throws -> Bool { do {
        let t = try load(table)
        let i = try need(t, id)
        return t.kids[i].isEmpty
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_IS_LEAF, [table, id])
        }
    }

    public static func leaves(_ table: [[String]]) throws -> [String] { do {
        let t = try load(table)
        return try preorder(t).filter { t.kids[$0.0].isEmpty }.map { t.ids[$0.0] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_LEAVES, [table])
        }
    }

    public static func subtreeSize(_ table: [[String]], _ id: String) throws -> Int { do {
        let t = try load(table)
        let i = try need(t, id)
        return 1 + descend(t, i).count
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_SUBTREE_SIZE, [table, id])
        }
    }

    public static func isDescendant(_ table: [[String]], _ id: String, _ ancestor: String) throws -> Bool { do {
        let t = try load(table)
        let i = try need(t, id)
        let a = try need(t, ancestor)
        return up(t, i).contains(a)
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_IS_DESCENDANT, [table, id, ancestor])
        }
    }

    public static func lowestCommonAncestor(_ table: [[String]], _ a: String, _ b: String) throws -> String? { do {
        let t = try load(table)
        let ia = try need(t, a)
        let ib = try need(t, b)
        let sa = Set([ia] + up(t, ia))
        for k in [ib] + up(t, ib) where sa.contains(k) { return t.ids[k] }
        return nil
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_LOWEST_COMMON_ANCESTOR, [table, a, b])
        }
    }

    public static func wouldCycle(_ table: [[String]], _ id: String, _ newParent: String) throws -> Bool { do {
        let t = try load(table)
        let i = try need(t, id)
        if newParent.isEmpty { return false }
        let p = try need(t, newParent)
        return p == i || up(t, p).contains(i)
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_WOULD_CYCLE, [table, id, newParent])
        }
    }

    public static func dfsOrder(_ table: [[String]], _ sort: Int) throws -> [[String]] { do {
        let t = try load(table)
        let s = try need01(sort)
        return try preorder(t, s, true).map { [$0.2!, t.ids[$0.0], String($0.1)] }
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_DFS_ORDER, [table, sort])
        }
    }

    public static func rollup(_ table: [[String]], _ agg: Int) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        if agg < 0 || agg > 3 { throw BizError.invalid("集計は 0〜3 です", errorCode: ComErrorCodes.badEnum) }
        let t = try LoadedTree(rows)
        var ps: [(Int, Int, Int)] = []
        for k in 0..<t.ids.count {
            let r = t.row[k]
            if r.count >= 3 && !r[2].isEmpty {
                let (m, sc) = try Bz.parseDec(r[2])
                ps.append((k, m, sc))
            }
        }
        var s = 0
        for (_, _, sc) in ps where sc > s { s = sc }
        var vals: [Int: Int] = [:]
        for (k, m, sc) in ps { vals[k] = try Bz.rescale(m, sc, s) }
        let order = try preorder(t)
        let n = t.ids.count
        var cnt = (0..<n).map { vals[$0] != nil ? 1 : 0 }
        var tot = (0..<n).map { Big(vals[$0] ?? 0) }
        var mx: [Int?] = (0..<n).map { vals[$0] }
        var mn: [Int?] = (0..<n).map { vals[$0] }
        for (k, _, _) in order.reversed() {
            let p = t.par[k]
            if p < 0 { continue }
            cnt[p] += cnt[k]
            tot[p] = tot[p] + tot[k]
            if let v = mx[k], mx[p] == nil || v > mx[p]! { mx[p] = v }
            if let v = mn[k], mn[p] == nil || v < mn[p]! { mn[p] = v }
        }
        var out: [[String]] = []
        for (k, _, _) in order {
            let own = vals[k].map { Bz.fmtDec($0, s) } ?? ""
            let tv: String
            if agg == 0 {
                tv = Bz.fmtDec(try Bz.ck(tot[k]), s)
            } else if agg == 1 {
                tv = String(cnt[k])
            } else if agg == 2 {
                tv = mx[k].map { Bz.fmtDec($0, s) } ?? ""
            } else {
                tv = mn[k].map { Bz.fmtDec($0, s) } ?? ""
            }
            out.append([t.ids[k], own, tv])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, TreeErrorCodes.LOOK_TREE_ROLLUP, [table, agg])
        }
    }
}
