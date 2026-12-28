// 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。
// id は出てきた順に 0 から番号を振って扱う（辞書のキーはコードポイントの並び Cps。正規等価にしない）。

final class LoadedTree {
    /// 出てきた順の id（重複は最初の行だけ）
    var ids: [String] = []
    /// id → 番号
    var index: [Cps: Int] = [:]
    /// 番号ごとの行（最初の行）
    var row: [[String]] = []
    /// 番号 → 出てきた回数（2 以上）
    var dups: [Int: Int] = [:]
    var rawpar: [String] = []
    /// 親の番号（根なら -1）
    var par: [Int] = []
    var orphans: [Int] = []
    var cyc: Set<Int> = []
    var kids: [[Int]] = []
    var roots: [Int] = []

    /// 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）
    init(_ rows: [[String]], tolerant: Bool = false) throws {
        for r in rows where r.count < 2 || r[0].isEmpty {
            throw BizError.invalid("行の形が不正です（子|親|…）", errorCode: TreeErrorCodes.badRow)
        }
        for r in rows {
            let k = cps(r[0])
            if let i = index[k] {
                dups[i] = (dups[i] ?? 1) + 1
                continue
            }
            index[k] = ids.count
            ids.append(r[0])
            row.append(r)
            rawpar.append(r[1])
        }
        par = [Int](repeating: -1, count: ids.count)
        for i in 0..<ids.count {
            let p = rawpar[i]
            if p.isEmpty {
                par[i] = -1
            } else if let j = index[cps(p)] {
                par[i] = j
            } else {
                par[i] = -1
                orphans.append(i)
            }
        }
        cyc = LoadedTree.cycleSet(ids.count, par)
        if !tolerant && (!dups.isEmpty || !cyc.isEmpty) {
            throw BizError.invalid("id の重複か循環があります", errorCode: TreeErrorCodes.dupOrCycle)
        }
        kids = [[Int]](repeating: [], count: ids.count)
        for i in 0..<ids.count {
            if par[i] < 0 { roots.append(i) } else { kids[par[i]].append(i) }
        }
    }

    /// 親をたどる辺でできる循環に含まれる番号の集合
    static func cycleSet(_ n: Int, _ par: [Int]) -> Set<Int> {
        var state = [UInt8](repeating: 0, count: n)
        var cyc = Set<Int>()
        for s in 0..<n {
            if state[s] != 0 { continue }
            var path: [Int] = []
            var u = s
            while u >= 0 && state[u] == 0 {
                state[u] = 1
                path.append(u)
                u = par[u]
            }
            if u >= 0 && state[u] == 1 {
                let j = path.firstIndex(of: u)!
                for v in path[j...] { cyc.insert(v) }
            }
            for v in path { state[v] = 2 }
        }
        return cyc
    }

    /// id の文字列順（コードポイント順）に並べた番号
    func sortedByName(_ xs: [Int]) -> [Int] {
        xs.sorted { before(ids[$0], ids[$1]) }
    }
}
