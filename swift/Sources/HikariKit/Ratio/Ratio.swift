// ratio.rate・ratio.series: 比率・伸び率・時系列。仕様は docs/analytics.md。

private let units = [100, 1000, 1]

/// (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0
private func decRatio(_ mn: Int, _ sn: Int, _ md: Big, _ sd: Int, _ factor: Int, _ d: Int, _ mode: Int) throws -> Int {
    var num = Big(mn) * factor
    var den = md
    if den.isNeg {
        num = num.negated
        den = den.negated
    }
    return try Bz.divRound(num, den, d + sd - sn, mode)
}

private func decRatio(_ mn: Int, _ sn: Int, _ md: Int, _ sd: Int, _ factor: Int, _ d: Int, _ mode: Int) throws -> Int {
    try decRatio(mn, sn, Big(md), sd, factor, d, mode)
}

private func needFlag(_ v: Int) throws -> Int {
    if v < 0 || v > 1 { throw BizError.invalid("0 か 1 です", errorCode: ComErrorCodes.badEnum) }
    return v
}

private func isDigits(_ s: ArraySlice<Unicode.Scalar>) -> Bool {
    !s.isEmpty && s.allSatisfy { $0.value >= 48 && $0.value <= 57 }
}

private func intOf(_ s: ArraySlice<Unicode.Scalar>) -> Int {
    var v = 0
    for c in s { v = v * 10 + Int(c.value - 48) }
    return v
}

/// 期の書き方（YYYY か YYYY-MM）→ (種類, 通し番号)
private func seriesKey(_ str: String) throws -> (Int, Int) {
    let s = cps(str)[...]
    if s.count == 4 && isDigits(s) {
        let y = intOf(s)
        if y < 1 { throw BizError.range("0000 年は扱えません", errorCode: RatioErrorCodes.yearZero) }
        return (0, y)
    }
    if s.count == 7 && s[s.startIndex + 4] == "-" && isDigits(s[s.startIndex..<s.startIndex + 4]) && isDigits(s[(s.startIndex + 5)...]) {
        let y = intOf(s[s.startIndex..<s.startIndex + 4])
        let mo = intOf(s[(s.startIndex + 5)...])
        if mo < 1 || mo > 12 { throw BizError.invalid("月が不正です", errorCode: RatioErrorCodes.badPeriodMonth) }
        if y < 1 { throw BizError.range("0000 年は扱えません", errorCode: RatioErrorCodes.yearZero) }
        return (1, y * 12 + mo - 1)
    }
    throw BizError.invalid("期の書き方が不正です", errorCode: RatioErrorCodes.badPeriodText)
}

public enum Rate {
    public static func percent(_ numer: String, _ denom: String, _ unit: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (nm, ns) = try Bz.parseDec(numer)
        let (dm, ds) = try Bz.parseDec(denom)
        if unit < 0 || unit > 2 { throw BizError.invalid("単位は 0〜2 です", errorCode: ComErrorCodes.badEnum) }
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if dm == 0 { return nil }
        return Bz.fmtDec(try decRatio(nm, ns, dm, ds, units[unit], d, m), d)
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_PERCENT, [numer, denom, unit, digits, mode])
        }
    }

    public static func share(_ values: [String], _ digits: Int, _ mode: Int) throws -> [String]? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return [] }
        let total = Stats.bsum(xs)
        if total.isZero { return nil }
        return try xs.map { Bz.fmtDec(try decRatio($0, S, total, S, 100, d, m), d) }
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_SHARE, [values, digits, mode])
        }
    }

    public static func shareFit(_ values: [String], _ digits: Int) throws -> [String]? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        if xs.contains(where: { $0 < 0 }) { throw BizError.invalid("値が負です", errorCode: RatioErrorCodes.negativeValue) }
        if xs.isEmpty { return [] }
        let total = Stats.bsum(xs)
        if total.isZero { return nil }
        _ = S
        let u = Big(100) * Big.pow10(d)
        var fl: [Big] = []
        var rem: [Big] = []
        for x in xs {
            let (q, r) = (Big(x) * u).divModFloor(total)
            fl.append(q)
            rem.append(r)
        }
        var sumFl = Big.zero
        for q in fl { sumFl = sumFl + q }
        let left = u - sumFl
        let order = Array(0..<xs.count).sorted { rem[$0] != rem[$1] ? rem[$0] > rem[$1] : $0 < $1 }
        let leftN = left.asInt ?? 0
        for i in order.prefix(Swift.max(0, leftN)) { fl[i] = fl[i] + Big.one }
        return fl.map { Bz.fmtDec($0, d) }
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_SHARE_FIT, [values, digits])
        }
    }

    public static func growth(_ current: String, _ previous: String, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (cm, cs) = try Bz.parseDec(current)
        let (pm, ps) = try Bz.parseDec(previous)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let s = Swift.max(cs, ps)
        let c = try Bz.rescale(cm, cs, s)
        let p = try Bz.rescale(pm, ps, s)
        if p == 0 { return nil }
        return Bz.fmtDec(try decRatio(c - p, s, Swift.abs(p), s, 100, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_GROWTH, [current, previous, digits, mode])
        }
    }

    public static func achievement(_ actual: String, _ target: String, _ cap: String, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (am, as_) = try Bz.parseDec(actual)
        let (tm, ts) = try Bz.parseDec(target)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        var capv: Big? = nil
        if !cap.isEmpty {
            let (cm, cs) = try Bz.parseDec(cap)
            if cm < 0 { throw BizError.invalid("上限が負です", errorCode: RatioErrorCodes.negativeValue) }
            capv = try Bz.divRoundNock(Big(cm), Big(1), d - cs, m)
        }
        if am < 0 || tm < 0 { throw BizError.invalid("実績・目標が負です", errorCode: RatioErrorCodes.negativeValue) }
        if tm == 0 { return nil }
        var v = Big(try decRatio(am, as_, tm, ts, 100, d, m))
        if let c = capv, v > c { v = c }
        return try Bz.fmtAns(v, d)
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_ACHIEVEMENT, [actual, target, cap, digits, mode])
        }
    }

    public static func contribution(_ current: [String], _ previous: [String], _ kind: Int, _ digits: Int, _ mode: Int) throws -> [String]? { do {
        let (cs_, sc) = try Bz.parseDlist(current)
        let (ps_, sp) = try Bz.parseDlist(previous)
        let k = try needFlag(kind)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if cs_.count != ps_.count { throw BizError.invalid("件数が違います", errorCode: RatioErrorCodes.countMismatch) }
        if cs_.isEmpty { return [] }
        let s = Swift.max(sc, sp)
        let cs2 = try Bz.realign(cs_, sc, s)
        let ps2 = try Bz.realign(ps_, sp, s)
        let cAll = Stats.bsum(cs2)
        let pAll = Stats.bsum(ps2)
        let den = k == 0 ? pAll : cAll - pAll
        if den.isZero { return nil }
        var out: [String] = []
        for i in 0..<cs2.count {
            out.append(Bz.fmtDec(try decRatio(cs2[i] - ps2[i], s, den, s, 100, d, m), d))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_CONTRIBUTION, [current, previous, kind, digits, mode])
        }
    }

    public static func seriesChange(_ table: [[String]], _ lag: Int, _ digits: Int, _ mode: Int) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        if lag < 1 || lag > 1200 { throw BizError.invalid("期数は 1〜1200 です", errorCode: RatioErrorCodes.badLag) }
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        for r in rows where r.count < 2 { throw BizError.invalid("行の列が足りません", errorCode: RatioErrorCodes.rowTooShort) }
        let keys = try rows.map { try seriesKey($0[0]) }
        let (xs, S) = try Bz.colDec(rows, 1, rowTooShort: RatioErrorCodes.rowTooShort)
        if rows.isEmpty { return [] }
        if Set(keys.map { $0.0 }).count > 1 { throw BizError.invalid("期の書き方がそろっていません", errorCode: RatioErrorCodes.periodStyleMixed) }
        var pos: [Int: Int] = [:]
        for (k, x) in zip(keys, xs) {
            if pos[k.1] != nil { throw BizError.invalid("同じ期が 2 回あります", errorCode: RatioErrorCodes.duplicatePeriod) }
            pos[k.1] = x
        }
        var out: [[String]] = []
        for i in 0..<rows.count {
            let x = xs[i]
            if let base = pos[keys[i].1 - lag] {
                if base == 0 {
                    out.append([rows[i][0], Bz.fmtDec(x, S), Bz.fmtDec(base, S), "", ""])
                } else {
                    let ratio = try decRatio(x, S, base, S, 100, d, m)
                    let growth = try decRatio(x - base, S, Swift.abs(base), S, 100, d, m)
                    out.append([rows[i][0], Bz.fmtDec(x, S), Bz.fmtDec(base, S), Bz.fmtDec(ratio, d), Bz.fmtDec(growth, d)])
                }
            } else {
                out.append([rows[i][0], Bz.fmtDec(x, S), "", "", ""])
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_RATE_SERIES_CHANGE, [table, lag, digits, mode])
        }
    }
}

public enum Series {
    public static func movingAverage(_ values: [String], _ window: Int, _ partial: Int, _ digits: Int, _ mode: Int) throws -> [String] { do {
        let (xs, S) = try Bz.parseDlist(values)
        if window < 1 || window > Bz.nMax { throw BizError.invalid("窓は 1〜100000 です", errorCode: RatioErrorCodes.badWindow) }
        let pt = try needFlag(partial)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        var pre: [Big] = [Big.zero]
        for x in xs { pre.append(pre[pre.count - 1] + Big(x)) }
        var out: [String] = []
        for i in 0..<xs.count {
            let lo = Swift.max(0, i - window + 1)
            let cnt = i - lo + 1
            if cnt < window && pt == 0 {
                out.append("")
            } else {
                out.append(Bz.fmtDec(try Bz.divRound(pre[i + 1] - pre[lo], Big(cnt), d - S, m), d))
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_SERIES_MOVING_AVERAGE, [values, window, partial, digits, mode])
        }
    }

    public static func cumulative(_ values: [String]) throws -> [String] { do {
        let (xs, S) = try Bz.parseDlist(values)
        var out: [String] = []
        var t = Big.zero
        for x in xs {
            t = t + Big(x)
            out.append(try Bz.fmtAns(t, S))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_SERIES_CUMULATIVE, [values])
        }
    }

    public static func cumulativeShare(_ values: [String], _ digits: Int, _ mode: Int) throws -> [String]? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return [] }
        let total = Stats.bsum(xs)
        if total.isZero { return nil }
        var out: [String] = []
        var t = Big.zero
        for x in xs {
            t = t + Big(x)
            out.append(Bz.fmtDec(try decRatio2(t, S, total, S, 100, d, m), d))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_SERIES_CUMULATIVE_SHARE, [values, digits, mode])
        }
    }

    public static func index(_ values: [String], _ basePos: Int, _ digits: Int, _ mode: Int) throws -> [String]? { do {
        let (xs, S) = try Bz.parseDlist(values)
        if basePos < 1 { throw BizError.invalid("基準の位置は 1 以上です", errorCode: RatioErrorCodes.badBasePosition) }
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if basePos > xs.count { throw BizError.invalid("基準の位置が件数を超えています", errorCode: RatioErrorCodes.badBasePosition) }
        let base = xs[basePos - 1]
        if base == 0 { return nil }
        return try xs.map { Bz.fmtDec(try decRatio($0, S, base, S, 100, d, m), d) }
        } catch let lookError {
            throw lookAt(lookError, RatioErrorCodes.LOOK_SERIES_INDEX, [values, basePos, digits, mode])
        }
    }
}

/// 分子が多倍長の decRatio（累計の構成比）
private func decRatio2(_ mn: Big, _ sn: Int, _ md: Big, _ sd: Int, _ factor: Int, _ d: Int, _ mode: Int) throws -> Int {
    var num = mn * factor
    var den = md
    if den.isNeg {
        num = num.negated
        den = den.negated
    }
    return try Bz.divRound(num, den, d + sd - sn, mode)
}
