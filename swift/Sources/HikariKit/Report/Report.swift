// report.break・report.page・report.format: 帳票・出力。並べ替えはしない（隣り合う行の比べ方）。仕様は docs/report.md。

private let keyMax = 8
private let perPageMax = 1000

private func isDigitsCps(_ s: Cps) -> Bool {
    !s.isEmpty && s.allSatisfy { $0.value >= 48 && $0.value <= 57 }
}

/// `1,2,3`（1 始まりの列番号）→ 配列。重複・0・形の誤りは !INVALID@what
private func cols(_ s: String, _ what: String) throws -> [Int] {
    if s.isEmpty { return [] }
    var out: [Int] = []
    var cur: Cps = []
    var parts: [Cps] = []
    for c in s.unicodeScalars {
        if c == "," {
            parts.append(cur)
            cur = []
        } else {
            cur.append(c)
        }
    }
    parts.append(cur)
    for p in parts {
        if !isDigitsCps(p) || p.count > 4 { throw BizError.invalid(at: what, "列番号が不正です", errorCode: ReportErrorCodes.badColumnList) }
        var v = 0
        for c in p { v = v * 10 + Int(c.value - 48) }
        if v < 1 { throw BizError.invalid(at: what, "列番号が不正です", errorCode: ReportErrorCodes.badColumnList) }
        if out.contains(v) { throw BizError.invalid(at: what, "列番号が重複しています", errorCode: ReportErrorCodes.badColumnList) }
        out.append(v)
    }
    return out
}

/// 全部の行の列数が同じであること（列数を返す）
func rect(_ rows: [[String]], _ minw: Int = 1) throws -> Int {
    if rows.isEmpty { return 0 }
    let w = rows[0].count
    for r in rows where r.count != w { throw BizError.invalid("行の列数がそろっていません", errorCode: ReportErrorCodes.raggedRows) }
    if w < minw { throw BizError.invalid("列がありません", errorCode: ReportErrorCodes.noColumns) }
    return w
}

/// 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0
private func levels(_ rows: [[String]], _ keys: [Int]) -> [Int] {
    var out: [Int] = []
    for i in 0..<rows.count {
        var lv = 0
        if i > 0 {
            for (j, k) in keys.enumerated() where !same(rows[i][k - 1], rows[i - 1][k - 1]) {
                lv = j + 1
                break
            }
        }
        out.append(lv)
    }
    return out
}

public enum ReportBreak {
    private static let known: [String] = ["keys", "sum", "grand", "labelcol", "single", "detail", "g"] + (1...keyMax).map { "s\($0)" }
    private static let runKnown = ["keys", "sum"]

    public static func insertTotals(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: known)
        let keys = try cols(sp.get("keys") ?? "", "keys")
        let sums = try cols(sp.get("sum") ?? "", "sum")
        let grand = try Bz.specInt(sp, "grand", lo: 0, hi: 1, default: 1)
        let single = try Bz.specInt(sp, "single", lo: 0, hi: 1, default: 1)
        let detail = try Bz.specInt(sp, "detail", lo: 0, hi: 1, default: 1)
        var labelcol: Int? = nil
        if let lc = sp.get("labelcol") {
            let lcs = try cols(lc, "labelcol")
            if lcs.count != 1 { throw BizError.invalid(at: "labelcol", "labelcol は列 1 つです", errorCode: ReportErrorCodes.badLabelColumn) }
            labelcol = lcs[0]
        }
        if keys.count > keyMax { throw BizError.invalid(at: "keys", "キーは 8 つまでです", errorCode: ReportErrorCodes.tooManyKeys) }
        if !Set(keys).isDisjoint(with: Set(sums)) { throw BizError.invalid(at: "sum", "キーの列は合計できません", errorCode: ReportErrorCodes.sumKeyOverlap) }
        if let l = labelcol, keys.contains(l) || sums.contains(l) {
            throw BizError.invalid(at: "labelcol", "見出しの列がキー・合計の列と重なっています", errorCode: ReportErrorCodes.badLabelColumn)
        }
        let nKeys = keys.count
        var labels: [Int: String] = [:]
        for j in 1...keyMax { labels[j] = sp.get("s\(j)") ?? "小計" }
        let glabel = sp.get("g") ?? "合計"
        for name in sp.names {
            let u = cps(name)
            if u.count >= 1 && u[0] == "s" && isDigitsCps(Array(u[1...])) {
                var v = 0
                for c in u[1...] { v = v * 10 + Int(c.value - 48) }
                if v > nKeys { throw BizError.invalid(at: name, "キーの数より大きい段の見出しです", errorCode: ReportErrorCodes.badLevelLabel) }
            }
        }
        let w = try rect(rows)
        for c in keys + sums + (labelcol.map { [$0] } ?? []) where c > w {
            throw BizError.invalid("列番号が列数を超えています", errorCode: ReportErrorCodes.columnOutOfTable)
        }
        if rows.isEmpty { return [] }
        // 合計する列ごとの桁数
        var sc: [Int] = []
        var xs: [[Int]] = []
        for c in sums {
            var ps: [(Int, Int)] = []
            for r in rows { ps.append(try Bz.parseDec(r[c - 1])) }
            var S = 0
            for (_, s) in ps where s > S { S = s }
            sc.append(S)
            xs.append(try ps.map { try Bz.rescale($0.0, $0.1, S) })
        }
        let lv = levels(rows, keys)
        let n = rows.count
        var out: [[String]] = []
        // 段ごとの小計の積み上げ（0 番目は全体の合計）
        var acc = [[Big]](repeating: [Big](repeating: .zero, count: sums.count), count: nKeys + 1)
        var cnt = [Int](repeating: 0, count: nKeys + 1)

        func totalRow(_ level: Int, _ iLast: Int) throws -> [String] {
            var row = [String](repeating: "", count: w)
            for j in 0..<level { row[keys[j] - 1] = rows[iLast][keys[j] - 1] }
            for (si, c) in sums.enumerated() { row[c - 1] = try Bz.fmtAns(acc[level][si], sc[si]) }
            if let l = labelcol { row[l - 1] = level >= 1 ? labels[level]! : glabel }
            return [level >= 1 ? "S\(level)" : "G"] + row
        }

        func close(_ levelFrom: Int, _ iLast: Int) throws {
            var lev = nKeys
            while lev >= levelFrom {
                if cnt[lev] >= 2 || single == 1 { out.append(try totalRow(lev, iLast)) }
                acc[lev] = [Big](repeating: .zero, count: sums.count)
                cnt[lev] = 0
                lev -= 1
            }
        }

        for i in 0..<n {
            if i > 0 && lv[i] > 0 { try close(lv[i], i - 1) }
            if detail == 1 { out.append(["D"] + rows[i]) }
            for lev in 0...nKeys {
                for si in 0..<sums.count { acc[lev][si] = acc[lev][si] + Big(xs[si][i]) }
                cnt[lev] += 1
            }
        }
        try close(1, n - 1)
        if grand == 1 { out.append(try totalRow(0, n - 1)) }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_BREAK_INSERT_TOTALS, [table, spec])
        }
    }

    public static func breakLevels(_ table: [[String]], _ keys: String) throws -> [Int] { do {
        let rows = try Bz.needRows(table)
        let ks = try cols(keys, "keys")
        if ks.count > keyMax { throw BizError.invalid(at: "keys", "キーは 8 つまでです", errorCode: ReportErrorCodes.tooManyKeys) }
        let w = try rect(rows)
        if ks.contains(where: { $0 > w }) { throw BizError.invalid("列番号が列数を超えています", errorCode: ReportErrorCodes.columnOutOfTable) }
        return levels(rows, ks)
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_BREAK_BREAK_LEVELS, [table, keys])
        }
    }

    public static func runningTotal(_ table: [[String]], _ spec: String) throws -> [String] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: runKnown)
        let keys = try cols(sp.get("keys") ?? "", "keys")
        let sc = try cols(sp.get("sum") ?? "", "sum")
        if sc.count != 1 { throw BizError.invalid(at: "sum", "sum は列 1 つです", errorCode: ReportErrorCodes.badSumCount) }
        if keys.count > keyMax { throw BizError.invalid(at: "keys", "キーは 8 つまでです", errorCode: ReportErrorCodes.tooManyKeys) }
        let w = try rect(rows)
        if (keys + sc).contains(where: { $0 > w }) { throw BizError.invalid("列番号が列数を超えています", errorCode: ReportErrorCodes.columnOutOfTable) }
        var ps: [(Int, Int)] = []
        for r in rows { ps.append(try Bz.parseDec(r[sc[0] - 1])) }
        if rows.isEmpty { return [] }
        var S = 0
        for (_, s) in ps where s > S { S = s }
        let xs = try ps.map { try Bz.rescale($0.0, $0.1, S) }
        let lv = levels(rows, keys)
        var out: [String] = []
        var t = Big.zero
        for (i, x) in xs.enumerated() {
            if lv[i] > 0 { t = .zero }
            t = t + Big(x)
            out.append(try Bz.fmtAns(t, S))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_BREAK_RUNNING_TOTAL, [table, spec])
        }
    }
}

/// 行の種類（D・G・S1〜S8）
private struct Kind {
    let isD: Bool
    /// S の段（S 以外は 0）
    let level: Int
}

private func kinds(_ ks: [String]) throws -> [Kind] {
    var out: [Kind] = []
    for k in ks {
        let u = cps(k)
        if u.count == 1 && u[0] == "D" {
            out.append(Kind(isD: true, level: 0))
        } else if u.count == 1 && u[0] == "G" {
            out.append(Kind(isD: false, level: 0))
        } else if u.count == 2 && u[0] == "S" && u[1].value >= 49 && u[1].value <= 56 {
            out.append(Kind(isD: false, level: Int(u[1].value - 48)))
        } else {
            throw BizError.invalid("行の種類が不正です", errorCode: ReportErrorCodes.badRowKind)
        }
    }
    return out
}

private func pageStarts(_ kinds: [Kind], _ perPage: Int, _ sp: Spec) throws -> [Int] {
    let head = try Bz.specInt(sp, "head", lo: 0, hi: perPageMax, default: 0)
    let keep = try Bz.specInt(sp, "keep", lo: 0, hi: 1, default: 1)
    let newpage = try Bz.specInt(sp, "newpage", lo: 0, hi: keyMax, default: 0)
    let cap = perPage - head
    if cap < 1 { throw BizError.invalid(at: "head", "見出しの行数が 1 ページの行数以上です", errorCode: ReportErrorCodes.headTooLarge) }
    let n = kinds.count
    var starts: [Int] = []
    if n == 0 { return starts }
    var pageStart = 0
    starts.append(0)
    var forced = false
    for i in 0..<n {
        if i > pageStart {
            let cnt = i - pageStart
            var newp = false
            var j = i
            if forced {
                newp = true
                j = i
            } else if cnt >= cap {
                newp = true
                j = i
                if keep == 1 && !kinds[i].isD {
                    var t = i
                    while t > pageStart + 1 && !kinds[t].isD { t -= 1 }
                    if kinds[t].isD { j = t }
                }
            }
            if newp {
                starts.append(j)
                pageStart = j
            }
        }
        let k = kinds[i]
        forced = newpage > 0 && k.level > 0 && k.level <= newpage
    }
    return starts
}

private func perPageOf(_ v: Int) throws -> Int {
    if v < 1 { throw BizError.invalid("1 ページの行数は 1 以上です", errorCode: ReportErrorCodes.perPageTooSmall) }
    if v > perPageMax { throw BizError.range("1 ページの行数は 1000 までです", errorCode: ReportErrorCodes.perPageTooLarge) }
    return v
}

public enum ReportPage {
    private static let known = ["head", "keep", "newpage"]

    public static func breaks(_ kindList: [String], _ perPage: Int, _ spec: String) throws -> [Int] { do {
        let ks = try kinds(try Bz.needList(kindList))
        let pp = try perPageOf(perPage)
        let sp = try Bz.parseSpec(spec, allowed: known)
        return try pageStarts(ks, pp, sp).map { $0 + 1 }
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_PAGE_BREAKS, [kindList, perPage, spec])
        }
    }

    public static func numbers(_ kindList: [String], _ perPage: Int, _ spec: String) throws -> [Int] { do {
        let ks = try kinds(try Bz.needList(kindList))
        let pp = try perPageOf(perPage)
        let sp = try Bz.parseSpec(spec, allowed: known)
        let starts = try pageStarts(ks, pp, sp)
        var out: [Int] = []
        var pg = 0
        var nxt = 0
        for i in 0..<ks.count {
            while nxt < starts.count && starts[nxt] <= i {
                pg += 1
                nxt += 1
            }
            out.append(pg)
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_PAGE_NUMBERS, [kindList, perPage, spec])
        }
    }

    public static func carry(_ amounts: [String], _ pages: [Int]) throws -> [[String]] { do {
        let items = try Bz.needList(amounts)
        let ps = try Bz.needList(pages)
        if items.count != ps.count { throw BizError.invalid("件数が違います", errorCode: ReportErrorCodes.countMismatch) }
        if ps.isEmpty { return [] }
        var bad = ps[0] != 1
        if !bad {
            for i in 1..<ps.count where !(ps[i] - ps[i - 1] == 0 || ps[i] - ps[i - 1] == 1) { bad = true }
        }
        if bad { throw BizError.invalid("ページ番号は 1 から 0 か 1 ずつ増えます", errorCode: ReportErrorCodes.badPageNumbers) }
        var parsed: [(Int, Int)?] = []
        for a in items { parsed.append(a.isEmpty ? nil : try Bz.parseDec(a)) }
        var S = 0
        for pr in parsed { if let p = pr, p.1 > S { S = p.1 } }
        let xs = try parsed.map { try $0.map { try Bz.rescale($0.0, $0.1, S) } ?? 0 }
        let npage = ps[ps.count - 1]
        var tot = [Big](repeating: .zero, count: npage + 1)
        for (p, x) in zip(ps, xs) { tot[p] = tot[p] + Big(x) }
        var out: [[String]] = []
        var cin = Big.zero
        for p in 1...npage {
            let cout = cin + tot[p]
            out.append([String(p), try Bz.fmtAns(cin, S), try Bz.fmtAns(tot[p], S), try Bz.fmtAns(cout, S)])
            cin = cout
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_PAGE_CARRY, [amounts, pages])
        }
    }
}

private func cpWidth(_ ch: Unicode.Scalar) throws -> Int {
    let o = ch.value
    if o < 0x20 || o == 0x7F { throw BizError.invalid("制御文字は幅を決められません", errorCode: ReportErrorCodes.controlChar) }
    if (o >= 0x20 && o <= 0x7E) || (o >= 0xFF61 && o <= 0xFF9F) { return 1 }
    return 2
}

private func width(_ s: Cps) throws -> Int {
    var w = 0
    for c in s { w += try cpWidth(c) }
    return w
}

private func needRange(_ v: Int, _ lo: Int, _ hi: Int, errorCode: String = ComErrorCodes.badEnum) throws -> Int {
    if v < lo || v > hi { throw BizError.invalid("範囲の外です", errorCode: errorCode) }
    return v
}

public enum ReportFormat {
    private static let blankKnown = ["cols", "mode", "starts"]

    public static func blankRepeats(_ table: [[String]], _ spec: String) throws -> [[String]] { do {
        let rows = try Bz.needRows(table)
        let sp = try Bz.parseSpec(spec, allowed: blankKnown)
        let cs = try cols(sp.get("cols") ?? "", "cols")
        let mode = try Bz.specInt(sp, "mode", lo: 0, hi: 1, default: 0)
        let st = try cols(sp.get("starts") ?? "", "starts")
        let w = try rect(rows)
        if cs.contains(where: { $0 > w }) { throw BizError.invalid("列番号が列数を超えています", errorCode: ReportErrorCodes.columnOutOfTable) }
        let starts = Set(st)
        var out: [[String]] = []
        for (i, r) in rows.enumerated() {
            var row = r
            if i > 0 && !starts.contains(i + 1) {
                let prev = rows[i - 1]
                var sameAll = true
                for c in cs {
                    let eq = same(r[c - 1], prev[c - 1])
                    if mode == 0 {
                        sameAll = sameAll && eq
                        if sameAll { row[c - 1] = "" }
                    } else if eq {
                        row[c - 1] = ""
                    }
                }
            }
            out.append(row)
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_FORMAT_BLANK_REPEATS, [table, spec])
        }
    }

    public static func displayWidth(_ text: String) throws -> Int { do {
        return try width(cps(text))
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_FORMAT_DISPLAY_WIDTH, [text])
        }
    }

    public static func fit(_ text: String, _ w0: Int, _ align: Int, _ overflow: Int) throws -> String { do {
        let w = try needRange(w0, 0, 1000, errorCode: ReportErrorCodes.badWidth)
        let al = try needRange(align, 0, 2)
        let ov = try needRange(overflow, 0, 1)
        var t = cps(text)
        var tw = try width(t)
        if tw > w {
            if ov == 0 { throw BizError.range("幅に入りません", errorCode: ReportErrorCodes.textTooWide) }
            var cut: Cps = []
            var acc = 0
            for ch in t {
                let cw = try cpWidth(ch)
                if acc + cw > w { break }
                cut.append(ch)
                acc += cw
            }
            t = cut
            tw = acc
        }
        let extra = w - tw
        let sp: (Int) -> String = { String(repeating: " ", count: $0) }
        if al == 0 { return str(t) + sp(extra) }
        if al == 1 { return sp(extra) + str(t) }
        let left = extra / 2
        return sp(left) + str(t) + sp(extra - left)
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_FORMAT_FIT, [text, w0, align, overflow])
        }
    }

    public static func amount(_ value: String, _ w0: Int, _ negStyle: Int, _ comma: Bool, _ fullwidth: Bool) throws -> String { do {
        let (m, sc) = try Bz.parseDec(value)
        let w = try needRange(w0, 0, 1000, errorCode: ReportErrorCodes.badWidth)
        let ns = try needRange(negStyle, 0, 4)
        let neg = m < 0
        let body = cps(Bz.fmtDec(m < 0 ? -m : m, sc))
        var ip: Cps = body
        var fp: Cps = []
        if let dot = body.firstIndex(of: ".") {
            ip = Array(body[0..<dot])
            fp = Array(body[(dot + 1)...])
        }
        if comma {
            var g: [Cps] = []
            while ip.count > 3 {
                g.append(Array(ip[(ip.count - 3)...]))
                ip = Array(ip[0..<(ip.count - 3)])
            }
            g.append(ip)
            var joined: Cps = []
            for (i, part) in g.reversed().enumerated() {
                if i > 0 { joined.append(",") }
                joined.append(contentsOf: part)
            }
            ip = joined
        }
        var s: Cps = ip + (fp.isEmpty ? [] : ["."] + fp)
        if fullwidth {
            var res: Cps = []
            for ch in s {
                if ch == "," {
                    res.append("，")
                } else if ch == "." {
                    res.append("．")
                } else {
                    res.append(Unicode.Scalar(0xFF10 + (ch.value - 48))!)
                }
            }
            s = res
        }
        if neg {
            if ns == 0 {
                s = [fullwidth ? "－" : "-"] + s
            } else if ns == 1 {
                s = ["▲"] + s
            } else if ns == 2 {
                s = ["△"] + s
            } else if ns == 3 {
                s = fullwidth ? ["（"] + s + ["）"] : ["("] + s + [")"]
            } else {
                s = s + [fullwidth ? "－" : "-"]
            }
        }
        let tw = try width(s)
        if tw > w && w > 0 { throw BizError.range("幅に入りません", errorCode: ReportErrorCodes.textTooWide) }
        if w > 0 {
            let unit = fullwidth ? 2 : 1
            let k = (w - tw) / unit
            let padc: Unicode.Scalar = fullwidth ? "　" : " "
            s = Cps(repeating: padc, count: k) + s
            if (w - tw) % unit != 0 { s = [" "] + s }
        }
        return str(s)
        } catch let lookError {
            throw lookAt(lookError, ReportErrorCodes.LOOK_FORMAT_AMOUNT, [value, w0, negStyle, comma, fullwidth])
        }
    }
}
