// aggregate.period・age・histogram・cross・group: 期間・分類の集計。仕様は docs/analytics.md。
// 依存: dates_calc（週・年度・四半期）・dates_terms（月度）。

private let spanMax = 36600
private let ageMax = 200
private let histMax = 10000

/// YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID
private func pdateOrd(_ s: String) throws -> Int {
    do { return try DatesCore.parseIso(s) } catch let e as HikariKitDateError { throw BizError.invalid("日付の形が不正です", errorCode: e.errorCode) }
}

private func calDate(_ n: Int) -> CalendarDate {
    let (y, m, d) = DatesCore.fromOrd(n)
    return CalendarDate(unchecked: y, m, d)
}

private func needBand(_ width: Int, _ openFrom: Int) throws {
    if width < 1 || width > 100 { throw BizError.invalid("幅は 1〜100 です", errorCode: AggregateErrorCodes.badBandWidth) }
    if openFrom < 0 || openFrom > ageMax { throw BizError.invalid("まとめる年齢は 0〜200 です", errorCode: AggregateErrorCodes.badOpenFrom) }
    if openFrom > 0 && openFrom % width != 0 { throw BizError.invalid("まとめる年齢は幅の倍数です", errorCode: AggregateErrorCodes.badOpenFrom) }
}

private func needUnit(_ unit: Int) throws -> Int {
    if unit < 0 || unit > 7 { throw BizError.invalid("単位は 0〜7 です", errorCode: ComErrorCodes.badEnum) }
    return unit
}

private func z(_ v: Int, _ w: Int) -> String { DatesCore.zpad(v, w) }

private func periodLabel(_ n: Int, _ unit: Int, _ start: Int, _ closing: Int, _ naming: Int) throws -> String {
    let d = calDate(n)
    switch unit {
    case 0: return DatesCore.fmtDate(n)
    case 1: return z(try DateCalc.isoWeekYear(d), 4) + "-W" + z(try DateCalc.isoWeek(d), 2)
    case 2: return z(d.year, 4) + "-" + z(d.month, 2)
    case 3: return z(try DateCalc.fiscalYear(d, startMonth: start), 4) + "-Q" + String(try DateCalc.fiscalQuarter(d, startMonth: start))
    case 4: return z(try DateCalc.fiscalYear(d, startMonth: start), 4) + "-H" + String(try DateCalc.fiscalHalf(d, startMonth: start))
    case 5: return z(try DateCalc.fiscalYear(d, startMonth: start), 4)
    case 6: return z(d.year, 4)
    default: return try Terms.fiscalMonth(d, closing, naming)
    }
}

private func sortedLabels<S: Sequence>(_ labels: S) -> [String] where S.Element == String {
    labels.sorted { before($0, $1) }
}

private func allLabels(_ n1: Int, _ n2: Int, _ unit: Int, _ start: Int, _ closing: Int, _ naming: Int) throws -> [String] {
    if n2 - n1 > spanMax { throw BizError.range("期間が長すぎます", errorCode: AggregateErrorCodes.periodTooLong) }
    var seen = Set<Cps>()
    var res: [String] = []
    var n = n1
    while n <= n2 {
        let l = try periodLabel(n, unit, start, closing, naming)
        if seen.insert(cps(l)).inserted { res.append(l) }
        n += 1
    }
    return sortedLabels(res)
}

public enum AggPeriod {
    private static let known = ["start", "closing", "naming", "fill"]

    /// 指定を読む。start は単位 3〜5、closing は単位 7 で必須
    private static func periodArgs(_ spec: String, _ unit: Int) throws -> (Int, Int, Int, Int) {
        let sp = try Bz.parseSpec(spec, allowed: known)
        if (unit == 3 || unit == 4 || unit == 5) && !sp.has("start") { throw BizError.invalid(at: "start", "start が必要です", errorCode: BizcoreErrorCodes.specMissingName) }
        if unit == 7 && !sp.has("closing") { throw BizError.invalid(at: "closing", "closing が必要です", errorCode: BizcoreErrorCodes.specMissingName) }
        let start = try Bz.specInt(sp, "start", lo: 1, hi: 12, default: 4)
        let closing = try Bz.specInt(sp, "closing", lo: 0, hi: 31, default: 31)
        let naming = try Bz.specInt(sp, "naming", lo: 0, hi: 1, default: 0)
        if unit == 7 && naming == 1 && closing > 28 { throw BizError.invalid(at: "naming", "naming=1 の締め日は 0〜28 です", errorCode: AggregateErrorCodes.badNamingClosing) }
        let fill = try Bz.specInt(sp, "fill", lo: 0, hi: 1, default: 0)
        return (start, closing, naming, fill)
    }

    public static func periodOf(_ date: String, _ unit: Int, _ spec: String) throws -> String { do {
        let n = try pdateOrd(date)
        let u = try needUnit(unit)
        let (start, closing, naming, _) = try periodArgs(spec, u)
        return try periodLabel(n, u, start, closing, naming)
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_PERIOD_PERIOD_OF, [date, unit, spec])
        }
    }

    public static func listPeriods(_ fromDate: String, _ toDate: String, _ unit: Int, _ spec: String) throws -> [String] { do {
        let a = try pdateOrd(fromDate)
        let b = try pdateOrd(toDate)
        let u = try needUnit(unit)
        let (start, closing, naming, _) = try periodArgs(spec, u)
        if a > b { throw BizError.invalid("開始が終了より後です", errorCode: DatesCalcErrorCodes.periodReversed) }
        return try allLabels(a, b, u, start, closing, naming)
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_PERIOD_LIST_PERIODS, [fromDate, toDate, unit, spec])
        }
    }

    public static func byPeriod(_ table: [[String]], _ unit: Int, _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let u = try needUnit(unit)
        let (start, closing, naming, fill) = try periodArgs(spec, u)
        var dates: [Int] = []
        for r in rows {
            if r.count < 2 { throw BizError.invalid("行の列が足りません", errorCode: AggregateErrorCodes.rowTooShort) }
            dates.append(try pdateOrd(r[0]))
        }
        let (xs, S) = try Bz.colDec(rows, 1, rowTooShort: AggregateErrorCodes.rowTooShort)
        if rows.isEmpty { return [] }
        var agg: [Cps: (Int, Big)] = [:]
        var names: [String] = []
        for (n, x) in zip(dates, xs) {
            let lab = try periodLabel(n, u, start, closing, naming)
            let key = cps(lab)
            if let (c, t) = agg[key] {
                agg[key] = (c + 1, t + Big(x))
            } else {
                agg[key] = (1, Big(x))
                names.append(lab)
            }
        }
        let labs: [String]
        if fill == 1 {
            labs = try allLabels(dates.min()!, dates.max()!, u, start, closing, naming)
        } else {
            labs = sortedLabels(names)
        }
        return try labs.map { lab in
            let v = agg[cps(lab)] ?? (0, Big.zero)
            return [lab, String(v.0), try Bz.fmtAns(v.1, S)]
        }
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_PERIOD_BY_PERIOD, [table, unit, spec])
        }
    }
}

public enum AggAge {
    private static func ageOf(_ birth: Int, _ on: Int) -> Int {
        let (by, bm, bd) = DatesCore.fromOrd(birth)
        let (oy, om, od) = DatesCore.fromOrd(on)
        var a = oy - by
        if om * 100 + od < bm * 100 + bd { a -= 1 }
        return a
    }

    public static func ageBand(_ age: Int, _ width: Int, _ openFrom: Int) throws -> String { do {
        if age < 0 { throw BizError.invalid("年齢が負です", errorCode: AggregateErrorCodes.ageNegative) }
        if age > ageMax { throw BizError.range("年齢は 200 までです", errorCode: AggregateErrorCodes.ageTooLarge) }
        try needBand(width, openFrom)
        if openFrom > 0 && age >= openFrom { return "\(openFrom)+" }
        let lo = age / width * width
        return "\(lo)-\(lo + width - 1)"
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_AGE_AGE_BAND, [age, width, openFrom])
        }
    }

    public static func byAgeBand(_ births: [String], _ asof: String, _ width: Int, _ openFrom: Int) throws -> [[String]] { do {
        let bs = try Bz.needList(births)
        let on = try pdateOrd(asof)
        try needBand(width, openFrom)
        let ds = try bs.map { try pdateOrd($0) }
        if ds.contains(where: { $0 > on }) { throw BizError.invalid("基準日より後の生年月日があります", errorCode: AggregateErrorCodes.birthAfterBaseDate) }
        if ds.isEmpty { return [] }
        let ages = ds.map { ageOf($0, on) }
        if ages.max()! > ageMax { throw BizError.range("年齢は 200 までです", errorCode: AggregateErrorCodes.ageTooLarge) }
        let key = ages.map { (openFrom > 0 && $0 >= openFrom) ? openFrom : $0 / width * width }
        let lo = key.min()!
        let hi = key.max()!
        var cnt: [Int: Int] = [:]
        for k in key { cnt[k, default: 0] += 1 }
        var out: [[String]] = []
        var k = lo
        while k <= hi {
            let lab = (openFrom > 0 && k >= openFrom) ? "\(openFrom)+" : "\(k)-\(k + width - 1)"
            out.append([lab, String(cnt[k] ?? 0)])
            k += width
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_AGE_BY_AGE_BAND, [births, asof, width, openFrom])
        }
    }
}

private func classIndex(_ x: Int, _ w: Int, _ st: Int, _ right: Int) -> Int {
    let q = x - st
    if right == 0 { return Bz.floorDiv(q, w) }
    return -Bz.floorDiv(-q, w) - 1
}

public enum AggHistogram {
    private static let known = ["width", "start", "right"]

    public static func bins(_ values: [String], _ spec: String) throws -> [[String]] { do {
        let (xs, S) = try Bz.parseDlist(values)
        let sp = try Bz.parseSpec(spec, allowed: known, required: ["width"])
        let (wm, ws) = try Bz.sDec(sp, "width")
        let (sm, ss) = sp.has("start") ? try Bz.sDec(sp, "start") : (0, 0)
        let right = try Bz.specInt(sp, "right", lo: 0, hi: 1, default: 0)
        if wm <= 0 { throw BizError.invalid(at: "width", "階級の幅は正です", errorCode: AggregateErrorCodes.badClassWidth) }
        if xs.isEmpty { return [] }
        let sh = Swift.max(S, ws, ss)
        let xs2 = try Bz.realign(xs, S, sh)
        let w = try Bz.rescale(wm, ws, sh)
        let st = try Bz.rescale(sm, ss, sh)
        let ks = xs2.map { classIndex($0, w, st, right) }
        let k0 = ks.min()!
        let k1 = ks.max()!
        if k1 - k0 + 1 > histMax { throw BizError.range("階級が多すぎます", errorCode: AggregateErrorCodes.tooManyClasses) }
        var cnt: [Int: Int] = [:]
        for k in ks { cnt[k, default: 0] += 1 }
        var out: [[String]] = []
        for k in k0...k1 {
            let lo = st + k * w
            out.append([try Bz.fmtAns(lo, sh), try Bz.fmtAns(lo + w, sh), String(cnt[k] ?? 0)])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_HISTOGRAM_BINS, [values, spec])
        }
    }

    public static func classOf(_ value: String, _ width: String, _ start: String, _ right: Int) throws -> [String] { do {
        let (vm, vs) = try Bz.parseDec(value)
        let (wm, ws) = try Bz.parseDec(width)
        let (sm, ss) = try Bz.parseDec(start)
        if right < 0 || right > 1 { throw BizError.invalid("right は 0 か 1 です", errorCode: ComErrorCodes.badEnum) }
        if wm <= 0 { throw BizError.invalid("階級の幅は正です", errorCode: AggregateErrorCodes.badClassWidth) }
        let sh = Swift.max(vs, ws, ss)
        let x = try Bz.rescale(vm, vs, sh)
        let w = try Bz.rescale(wm, ws, sh)
        let st = try Bz.rescale(sm, ss, sh)
        let k = classIndex(x, w, st, right)
        let lo = st + k * w
        return [try Bz.fmtAns(lo, sh), try Bz.fmtAns(lo + w, sh)]
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_HISTOGRAM_CLASS_OF, [value, width, start, right])
        }
    }
}

/// キーを並べる（first は出てきた順・asc はコードポイント順）
private func orderKeys(_ keys: [String], _ order: String) -> [String] {
    same(order, "first") ? keys : keys.sorted { before($0, $1) }
}

public enum AggCross {
    private static let known = ["agg", "order", "total", "label"]

    public static func crosstab(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: known)
        let agg = sp.get("agg") ?? "sum"
        let order = sp.get("order") ?? "first"
        let total = try Bz.specInt(sp, "total", lo: 0, hi: 1, default: 0)
        let label = sp.get("label") ?? "合計"
        if !(same(agg, "sum") || same(agg, "count")) { throw BizError.invalid(at: "agg", "agg は sum か count です", errorCode: AggregateErrorCodes.badAgg) }
        if !(same(order, "first") || same(order, "asc")) { throw BizError.invalid(at: "order", "order は first か asc です", errorCode: AggregateErrorCodes.badOrder) }
        let isSum = same(agg, "sum")
        for r in rows where r.count < (isSum ? 3 : 2) { throw BizError.invalid("行の列が足りません", errorCode: AggregateErrorCodes.rowTooShort) }
        let xs: [Int]
        let S: Int
        if isSum {
            (xs, S) = try Bz.colDec(rows, 2, rowTooShort: AggregateErrorCodes.rowTooShort)
        } else {
            (xs, S) = ([Int](repeating: 0, count: rows.count), 0)
        }
        if rows.isEmpty { return [] }
        var rIdx: [Cps: Int] = [:]
        var cIdx: [Cps: Int] = [:]
        var rk: [String] = []
        var ckeys0: [String] = []
        for r in rows {
            if rIdx[cps(r[0])] == nil {
                rIdx[cps(r[0])] = rk.count
                rk.append(r[0])
            }
            if cIdx[cps(r[1])] == nil {
                cIdx[cps(r[1])] = ckeys0.count
                ckeys0.append(r[1])
            }
        }
        let rkeys = orderKeys(rk, order)
        let ckeys = orderKeys(ckeys0, order)
        var cell: [Int: Big] = [:]
        let nc = ckeys0.count
        for (r, x) in zip(rows, xs) {
            let key = rIdx[cps(r[0])]! * nc + cIdx[cps(r[1])]!
            cell[key] = (cell[key] ?? .zero) + (isSum ? Big(x) : Big.one)
        }
        func f(_ v: Big) throws -> String {
            isSum ? try Bz.fmtAns(v, S) : String(try Bz.ck(v))
        }
        var out: [[String]] = [[""] + ckeys + (total == 1 ? [label] : [])]
        var coltot = [Big](repeating: .zero, count: ckeys.count)
        var grand = Big.zero
        for rkey in rkeys {
            var line = [rkey]
            var rt = Big.zero
            for (j, ckey) in ckeys.enumerated() {
                let v = cell[rIdx[cps(rkey)]! * nc + cIdx[cps(ckey)]!] ?? .zero
                line.append(try f(v))
                rt = rt + v
                coltot[j] = coltot[j] + v
            }
            grand = grand + rt
            if total == 1 { line.append(try f(rt)) }
            out.append(line)
        }
        if total == 1 {
            var last = [label]
            for v in coltot { last.append(try f(v)) }
            last.append(try f(grand))
            out.append(last)
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_CROSS_CROSSTAB, [table, spec])
        }
    }
}

public enum AggGroup {
    private static let known = ["order", "digits", "mode"]

    public static func groupBy(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: known)
        let order = sp.get("order") ?? "first"
        let d = try Bz.specInt(sp, "digits", lo: 0, hi: Bz.digFrac, default: 2)
        let m = try Bz.specInt(sp, "mode", lo: 0, hi: 3, default: 1)
        if !(same(order, "first") || same(order, "asc")) { throw BizError.invalid(at: "order", "order は first か asc です", errorCode: AggregateErrorCodes.badOrder) }
        let (xs, S) = try Bz.colDec(rows, 1, rowTooShort: AggregateErrorCodes.rowTooShort)
        if rows.isEmpty { return [] }
        var idx: [Cps: Int] = [:]
        var keys: [String] = []
        var g: [[Int]] = []
        for (r, x) in zip(rows, xs) {
            if let i = idx[cps(r[0])] {
                g[i].append(x)
            } else {
                idx[cps(r[0])] = keys.count
                keys.append(r[0])
                g.append([x])
            }
        }
        var out: [[String]] = []
        for key in orderKeys(keys, order) {
            let v = g[idx[cps(key)]!]
            let t = Stats.bsum(v)
            out.append([key, String(v.count), try Bz.fmtAns(t, S), Bz.fmtDec(v.min()!, S), Bz.fmtDec(v.max()!, S),
                        Bz.fmtDec(try Bz.scaledDiv(t, Big(v.count), S, d, m), d)])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, AggregateErrorCodes.LOOK_GROUP_GROUP_BY, [table, spec])
        }
    }
}
