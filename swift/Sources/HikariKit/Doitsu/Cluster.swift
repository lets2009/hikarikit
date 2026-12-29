/// 1 つの表の中の「同じ」を束ねる。
public enum Cluster {
    private typealias Core = DoitsuCore

    private struct Edge {
        let i: Int
        let j: Int
        let score: Int
        let per: [Int?]
    }

    private static func blockKey(_ kind: String, _ v: String, _ n: Int) throws -> [UInt32]? {
        let nv = try Core.normalize(kind, v)
        if nv.isEmpty { return nil }
        return kind == "phone" ? Array(nv.suffix(n)) : Array(nv.prefix(n))
    }

    private static func candidates(_ rows: [[String]], _ sp: Core.Spec) throws -> [(Int, Int)] {
        let n = rows.count
        if sp.block.isEmpty {
            if n * (n - 1) / 2 > sp.maxPairs { throw Core.bad("比べる組の数が max_pairs を超えています", errorCode: DoitsuErrorCodes.tooManyPairs) }
            var out: [(Int, Int)] = []
            out.reserveCapacity(n * (n - 1) / 2)
            for i in 0..<n { for j in (i + 1)..<max(n, i + 1) { out.append((i, j)) } }
            return out
        }
        var seen = Set<Int>()
        for b in sp.block {
            var buckets: [[UInt32]: [Int]] = [:]
            for (i, r) in rows.enumerated() {
                if let k = try blockKey(b.kind, Core.cell(r, b.col), b.weight) { buckets[k, default: []].append(i) }
            }
            for idx in buckets.values {
                for x in 0..<idx.count {
                    for y in (x + 1)..<max(idx.count, x + 1) {
                        seen.insert(idx[x] * n + idx[y])
                        if seen.count > sp.maxPairs { throw Core.bad("比べる組の数が max_pairs を超えています", errorCode: DoitsuErrorCodes.tooManyPairs) }
                    }
                }
            }
        }
        return seen.sorted().map { ($0 / n, $0 % n) }
    }

    private static func prepare(_ rows: [[String]], _ spec: String) throws -> (Core.Spec, [[Core.S]], [Edge]) {
        let sp = try Core.parseSpec(spec, ["fields", "threshold", "block", "max_pairs"])
        if !rows.isEmpty {
            let w = rows.map { $0.count }.max() ?? 0
            if (sp.fields + sp.block).contains(where: { $0.col > w }) { throw Core.bad("列の番号が表の幅を超えています", errorCode: DoitsuErrorCodes.columnBeyondWidth) }
        }
        let norms = try rows.map { try Core.normRow($0, sp.fields) }
        var edges: [Edge] = []
        for (i, j) in try candidates(rows, sp) {
            let (s, per) = Core.score(norms[i], norms[j], sp.fields)
            if s >= sp.threshold { edges.append(Edge(i: i, j: j, score: s, per: per)) }
        }
        return (sp, norms, edges)
    }

    /// 表 `rows` の各件をまとまりに束ね、件番号の順に `GroupRow` を返す。
    /// - Throws: `HikariKitDoitsuError`（spec・列・比べる組の数が不正のとき）
    public static func group(_ rows: [[String]], _ spec: String) throws -> [GroupRow] { do {
        let (sp, norms, edges) = try prepare(rows, spec)
        let n = rows.count
        var parent = Array(0..<n)
        func find(_ x0: Int) -> Int {
            var x = x0
            while parent[x] != x {
                parent[x] = parent[parent[x]]
                x = parent[x]
            }
            return x
        }
        var best = [(Int, Int)?](repeating: nil, count: n)
        for e in edges {
            let ri = find(e.i), rj = find(e.j)
            if ri != rj {
                if ri < rj { parent[rj] = ri } else { parent[ri] = rj }
            }
            for (a, b) in [(e.i, e.j), (e.j, e.i)] {
                if let cur = best[a] {
                    if e.score > cur.0 || (e.score == cur.0 && b < cur.1) { best[a] = (e.score, b) }
                } else {
                    best[a] = (e.score, b)
                }
            }
        }
        var out: [GroupRow] = []
        for i in 0..<n {
            let rep = find(i)
            let rs = rep == i ? 100 : Core.score(norms[i], norms[rep], sp.fields).0
            if let b = best[i] {
                out.append(GroupRow(index: i + 1, cluster: rep + 1, representative: rep + 1, representativeScore: rs, partner: b.1 + 1, partnerScore: b.0))
            } else {
                out.append(GroupRow(index: i + 1, cluster: rep + 1, representative: rep + 1, representativeScore: rs, partner: 0, partnerScore: 0))
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DoitsuErrorCodes.LOOK_CLUSTER_GROUP, [rows, spec])
        }
    }

    /// 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に `PairRow` で返す。
    /// - Throws: `HikariKitDoitsuError`（spec・列・比べる組の数が不正のとき）
    public static func pairs(_ rows: [[String]], _ spec: String) throws -> [PairRow] { do {
        let (sp, _, edges) = try prepare(rows, spec)
        return edges.map { PairRow(a: $0.i + 1, b: $0.j + 1, score: $0.score, detail: Core.fmtPer(sp.fields, $0.per)) }
        } catch let lookError {
            throw lookAt(lookError, DoitsuErrorCodes.LOOK_CLUSTER_PAIRS, [rows, spec])
        }
    }
}
