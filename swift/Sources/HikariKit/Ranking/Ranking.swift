// ranking.rank・ranking.abc: 順位づけ・ABC 分析。仕様は docs/analytics.md。

private func need01(_ v: Int) throws -> Int {
    if v < 0 || v > 1 { throw BizError.invalid("0 か 1 です", errorCode: ComErrorCodes.badEnum) }
    return v
}

private func needTies(_ v: Int) throws -> Int {
    if v < 0 || v > 3 { throw BizError.invalid("同順位の付け方は 0〜3 です", errorCode: ComErrorCodes.badEnum) }
    return v
}

/// 順位づけの並び（順位 1 が先頭）。同じ値は入力の順
private func orderIdx(_ xs: [Int], _ order: Int) -> [Int] {
    let idx = Array(0..<xs.count)
    if order == 0 {
        return idx.sorted { xs[$0] != xs[$1] ? xs[$0] > xs[$1] : $0 < $1 }
    }
    return idx.sorted { xs[$0] != xs[$1] ? xs[$0] < xs[$1] : $0 < $1 }
}

/// 各要素の順位（文字列）を入力の順に返す
private func ranks(_ xs: [Int], _ order: Int, _ ties: Int) -> ([String], [Int]) {
    let idx = orderIdx(xs, order)
    var out = [String](repeating: "", count: xs.count)
    var pos = 0
    var dense = 0
    while pos < idx.count {
        var q = pos
        while q < idx.count && xs[idx[q]] == xs[idx[pos]] { q += 1 }
        dense += 1
        let k = q - pos
        for t in pos..<q {
            let r: String
            if ties == 0 {
                r = String(pos + 1)
            } else if ties == 1 {
                r = String(dense)
            } else if ties == 2 {
                let v2 = 2 * (pos + 1) + k - 1
                r = "\(v2 / 2).\(v2 % 2 != 0 ? 5 : 0)"
            } else {
                r = String(t + 1)
            }
            out[idx[t]] = r
        }
        pos = q
    }
    return (out, idx)
}

public enum Rank {
    public static func rank(_ values: [String], _ order: Int, _ ties: Int) throws -> [String] { do {
        let (xs, _) = try Bz.parseDlist(values)
        let o = try need01(order)
        let t = try needTies(ties)
        return ranks(xs, o, t).0
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_RANK_RANK, [values, order, ties])
        }
    }

    public static func rankTable(_ table: [[String]], _ order: Int, _ ties: Int) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let o = try need01(order)
        let t = try needTies(ties)
        let (xs, _) = try Bz.colDec(rows, 1, rowTooShort: RankingErrorCodes.rowTooShort)
        let (rk, idx) = ranks(xs, o, t)
        return idx.map { [rows[$0][0], rows[$0][1], rk[$0]] }
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_RANK_RANK_TABLE, [table, order, ties])
        }
    }

    public static func topN(_ table: [[String]], _ n: Int, _ order: Int, _ withTies: Bool) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        if n < 0 { throw BizError.invalid("件数が負です", errorCode: RankingErrorCodes.topNNegative) }
        if n > Bz.nMax { throw BizError.range("件数が多すぎます", errorCode: RankingErrorCodes.topNTooLarge) }
        let o = try need01(order)
        let (xs, _) = try Bz.colDec(rows, 1, rowTooShort: RankingErrorCodes.rowTooShort)
        let (rk, idx) = ranks(xs, o, 0)
        if n == 0 || rows.isEmpty { return [] }
        var cut = Swift.min(n, idx.count)
        if withTies {
            while cut < idx.count && xs[idx[cut]] == xs[idx[cut - 1]] { cut += 1 }
        }
        return idx[0..<cut].map { [rk[$0], rows[$0][0], rows[$0][1]] }
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_RANK_TOP_N, [table, n, order, withTies])
        }
    }

    public static func percentRank(_ values: [String], _ value: String, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let (vm, vs) = try Bz.parseDec(value)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let S2 = Swift.max(S, vs)
        let xs2 = try Bz.realign(xs, S, S2)
        let v2 = try Bz.rescale(vm, vs, S2)
        let n = xs2.count
        if n < 2 || !xs2.contains(v2) { return nil }
        let less = xs2.reduce(0) { $0 + ($1 < v2 ? 1 : 0) }
        return Bz.fmtDec(try Bz.scaledDiv(Big(less * 100), Big(n - 1), 0, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_RANK_PERCENT_RANK, [values, value, digits, mode])
        }
    }

    public static func deviationScore(_ values: [String], _ digits: Int, _ mode: Int) throws -> [String] { do {
        let (xs, _) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let n = xs.count
        if n == 0 { return [] }
        let (w, tt) = Stats.ss(xs)
        var out: [String] = []
        let base = Big(50) * Big.pow10(d)
        for x in xs {
            if w.isZero {
                out.append(Bz.fmtDec(base, d))
                continue
            }
            let dev = Big(n) * Big(x - xs[0]) - tt
            let v = Big(try Bz.sqrtRatioRound(dev * dev, w, d + 1, m))
            out.append(try Bz.fmtAns(base + (dev.isNeg ? v.negated : v), d))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_RANK_DEVIATION_SCORE, [values, digits, mode])
        }
    }
}

/// spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数
private func pct2(_ sp: Spec, _ name: String) throws -> Int {
    let (mm, sc) = try Bz.sDec(sp, name)
    if sc > 2 { throw BizError.invalid(at: name, "小数点以下は 2 桁までです", errorCode: RankingErrorCodes.percentTooManyDecimals) }
    return mm * (try Bz.pow10(2 - sc))
}

private func pct2Arg(_ s: String) throws -> Int {
    let (mm, sc) = try Bz.parseDec(s)
    if sc > 2 { throw BizError.invalid("小数点以下は 2 桁までです", errorCode: RankingErrorCodes.percentTooManyDecimals) }
    return mm * (try Bz.pow10(2 - sc))
}

public enum Abc {
    private static let known = ["a", "b", "edge", "digits", "mode"]

    public static func classify(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: known, required: ["a", "b"])
        let a100 = try pct2(sp, "a")
        let b100 = try pct2(sp, "b")
        if !(0 < a100 && a100 < b100 && b100 <= 10000) { throw BizError.invalid(at: "b", "境目は 0 < a < b <= 100 です", errorCode: RankingErrorCodes.badAbcBoundary) }
        let edge = try Bz.specInt(sp, "edge", lo: 0, hi: 1, default: 0)
        let d = try Bz.specInt(sp, "digits", lo: 0, hi: Bz.digFrac, default: 2)
        let m = try Bz.specInt(sp, "mode", lo: 0, hi: 3, default: 1)
        let (xs, S) = try Bz.colDec(rows, 1, rowTooShort: RankingErrorCodes.rowTooShort)
        if xs.contains(where: { $0 < 0 }) { throw BizError.invalid("金額が負です", errorCode: RankingErrorCodes.negativeAmount) }
        if rows.isEmpty { return [] }
        let total = Stats.bsum(xs)
        if total.isZero { throw BizError.invalid("合計が 0 です", errorCode: RankingErrorCodes.totalZero) }
        let idx = Array(0..<xs.count).sorted { xs[$0] != xs[$1] ? xs[$0] > xs[$1] : $0 < $1 }
        var out: [[String]] = []
        var cum = Big.zero
        var rk = 0
        let A = Big(a100) * total
        let B = Big(b100) * total
        for i in idx {
            rk += 1
            let before = cum
            cum = cum + Big(xs[i])
            let ref = edge == 0 ? cum : before
            let lhs = ref * 10000
            let cls: String
            if edge == 0 {
                cls = lhs <= A ? "A" : (lhs <= B ? "B" : "C")
            } else {
                cls = lhs < A ? "A" : (lhs < B ? "B" : "C")
            }
            let share = try Bz.scaledDiv(Big(xs[i]) * 100, total, 0, d, m)
            let cs = try Bz.scaledDiv(cum * 100, total, 0, d, m)
            out.append([String(rk), rows[i][0], Bz.fmtDec(xs[i], S), Bz.fmtDec(share, d), Bz.fmtDec(cs, d), cls])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_ABC_CLASSIFY, [table, spec])
        }
    }

    public static func summary(_ result: [[String]], _ digits: Int, _ mode: Int) throws -> [[String]]? { do {
        let rows = try Bz.needRows(result)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let (xs, S) = try Bz.colDec(rows, 2, rowTooShort: RankingErrorCodes.rowTooShort)
        for r in rows {
            if r.count < 6 || !(same(r[5], "A") || same(r[5], "B") || same(r[5], "C")) {
                throw BizError.invalid("classify の結果の形ではありません", errorCode: RankingErrorCodes.badClassifyResult)
            }
        }
        var cnt = [0, 0, 0]
        var amt = [Big.zero, Big.zero, Big.zero]
        var total = Big.zero
        for (r, x) in zip(rows, xs) {
            let k = same(r[5], "A") ? 0 : (same(r[5], "B") ? 1 : 2)
            cnt[k] += 1
            amt[k] = amt[k] + Big(x)
            total = total + Big(x)
        }
        if total.isZero { return nil }
        var out: [[String]] = []
        for (k, c) in ["A", "B", "C"].enumerated() {
            out.append([c, String(cnt[k]), try Bz.fmtAns(amt[k], S),
                        Bz.fmtDec(try Bz.scaledDiv(amt[k] * 100, total, 0, d, m), d)])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_ABC_SUMMARY, [result, digits, mode])
        }
    }

    public static func paretoCount(_ values: [String], _ pct: String) throws -> Int? { do {
        let (xs, _) = try Bz.parseDlist(values)
        let p = try pct2Arg(pct)
        if !(0 < p && p <= 10000) { throw BizError.invalid("累積構成比は 0 より大きく 100 以下です", errorCode: RankingErrorCodes.badParetoPercent) }
        if xs.contains(where: { $0 < 0 }) { throw BizError.invalid("金額が負です", errorCode: RankingErrorCodes.negativeAmount) }
        let total = Stats.bsum(xs)
        if total.isZero { return nil }
        var cum = Big.zero
        let target = Big(p) * total
        let sorted = xs.sorted(by: >)
        var k = 0
        repeat {   // 全部足せば cum = total で、p は 100% 以下なので、必ず途中で止まる
            cum = cum + Big(sorted[k])
            k += 1
        } while cum * 10000 < target
        return k
        } catch let lookError {
            throw lookAt(lookError, RankingErrorCodes.LOOK_ABC_PARETO_COUNT, [values, pct])
        }
    }
}
