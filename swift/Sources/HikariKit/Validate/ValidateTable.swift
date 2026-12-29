// 表の検査（validate.table.*）。

public enum ValidateTable {
    private typealias M = Mg
    private typealias R = ValidateRule

    private static func optsCheck(_ options: String) throws -> (Bool, Bool, Bool, Bool, Int) {
        let o = try M.parseOpts(options, ["header", "trim", "nulls", "all", "max_errors"])
        return (try M.optInt(o, "header", 0, 1, 0) == 1, try M.optInt(o, "trim", 0, 1, 0) == 1, try M.optInt(o, "nulls", 0, 1, 0) == 1,
                try M.optInt(o, "all", 0, 1, 0) == 1, try M.optInt(o, "max_errors", 1, 10_000_000, 1_000_000))
    }

    private static func colOk(_ x: String) -> Bool {
        M.isDig(x) && x.utf8.count <= 4 && x.utf8.first != 0x30 && M.atoi(x) <= M.maxCols
    }

    private static func keyCols(_ cols: [String]) throws -> [Int] {
        if cols.isEmpty || cols.count > 20 { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badKeyColumns) }
        var out: [Int] = []
        for c in cols {
            if !colOk(c) { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badKeyColumns) }
            let n = M.atoi(c)
            if out.contains(n) { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badKeyColumns) }
            out.append(n)
        }
        return out
    }

    private static func tupKey(_ xs: [String]) -> Key {
        var b: Key = []
        for x in xs { b.append(contentsOf: Array("\(x.utf8.count):".utf8) + Array(x.utf8)) }
        return b
    }

    private static func allBlank(_ xs: [String]) -> Bool { xs.allSatisfy { M.strip(cps($0)).isEmpty } }

    private static func joinInts(_ xs: [Int], _ sep: String) -> String { xs.map { String($0) }.joined(separator: sep) }

    private struct Row {
        var n: Int
        var row: [String]
    }

    private static func dataRows(_ table: [[String]], _ header: Bool) throws -> [Row] {
        try M.checkTable(table)
        var out: [Row] = []
        for (i, r) in table.enumerated() where !(header && i == 0) { out.append(Row(n: i + 1, row: r)) }
        return out
    }

    // ---- 行の間の検査
    private static let rowKinds = ["le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany"]

    private struct RowRule {
        var kind: String
        var cols: [Int]
        var extra: String
    }

    private static func prepRowRules(_ rr: [[String]]) throws -> [RowRule] {
        if rr.count > 10000 { throw BizError.range(errorCode: ValidateErrorCodes.tooManyRules) }
        var out: [RowRule] = []
        for (idx, r) in rr.enumerated() {
            let bad = BizError.invalid(at: "rules:\(idx + 1)", "", errorCode: ValidateErrorCodes.badRuleRow)
            func col(_ x: String) throws -> Int {
                if !colOk(x) { throw bad }
                return M.atoi(x)
            }
            if r.isEmpty || !rowKinds.contains(where: { same($0, r[0]) }) { throw bad }
            let k = r[0]
            if ["le", "lt", "eq", "ne"].contains(where: { same($0, k) }) {
                if (r.count != 3 && r.count != 4) || (r.count == 4 && !same(r[3], "n") && !same(r[3], "d") && !same(r[3], "s")) { throw bad }
                out.append(RowRule(kind: k, cols: [try col(r[1]), try col(r[2])], extra: r.count == 4 ? r[3] : "n"))
            } else if same(k, "sumeq") {
                if r.count < 3 { throw bad }
                out.append(RowRule(kind: k, cols: try r[1...].map { try col($0) }, extra: ""))
            } else if same(k, "prodeq") {
                if r.count != 4 { throw bad }
                out.append(RowRule(kind: k, cols: try r[1...].map { try col($0) }, extra: ""))
            } else if same(k, "reqif") {
                if r.count != 4 { throw bad }
                out.append(RowRule(kind: k, cols: [try col(r[1]), try col(r[3])], extra: r[2]))
            } else {
                if r.count < 3 { throw bad }
                out.append(RowRule(kind: k, cols: try r[1...].map { try col($0) }, extra: ""))
            }
        }
        return out
    }

    private struct CmpVal {
        var d: Mg.Dec?
        var s: String
    }

    private static func readCmp(_ v: String, _ t: String) -> CmpVal? {
        if same(t, "n") { return (try? M.readNumber(v, 0)).map { CmpVal(d: $0, s: "") } }
        if same(t, "d") { return (try? DateText.parseDate(M.strip(v))).map { CmpVal(d: nil, s: $0.description) } }
        return CmpVal(d: nil, s: v)
    }

    private static func cmpVals(_ a: CmpVal, _ b: CmpVal, _ t: String) -> Int {
        if same(t, "n"), let x = a.d, let y = b.d { return M.decCmp(x, y) }
        let ka = key(a.s), kb = key(b.s)
        return ka == kb ? 0 : (keyLess(ka, kb) ? -1 : 1)
    }

    public static func check(_ table: [[String]], _ rs: [[String]], _ options: String) throws -> [[String]] { do {
        let (header, trim, nulls, allf, maxe) = try optsCheck(options)
        let cols = try R.prepRules(rs)
        try M.checkTable(table)
        var out: [[String]] = []
        for (idx, row) in table.enumerated() {
            let ri = idx + 1
            if header && ri == 1 { continue }
            for (col, rules) in cols {
                let raw = M.cell(row, col)
                let v = trim ? M.strip(raw) : raw
                let blank = nulls ? M.isBlank(v) : M.strip(cps(v)).isEmpty
                for rp in rules {
                    guard let rd = R.ruleDef(rp.kind) else { throw BizError.invalid("不正な値です") }
                    let code = rd.code
                    let bad: Bool
                    if same(rp.kind, "required") {
                        bad = blank
                    } else if blank {
                        continue
                    } else if let f = rd.f {
                        bad = !((try? f(v, rp.p)) ?? false)
                    } else {
                        bad = true
                    }
                    if bad {
                        out.append([String(ri), String(col), String(code), ValidateCore.reason(code), raw])
                        if out.count >= maxe { return out }
                        if !allf { break }
                        if same(rp.kind, "required") { break }
                    }
                }
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_CHECK, [table, rs, options])
        }
    }

    private static func normNum(_ s: String) -> String {
        var u = Array(s.utf8)
        var k = 0
        while k < u.count && u[k] == 0x30 { k += 1 }
        u = Array(u[k...])
        return u.isEmpty ? "0" : String(decoding: u, as: UTF8.self)
    }

    public static func summary(_ errors: [[String]]) throws -> [[String]] { do {
        if errors.contains(where: { $0.count != 5 }) { throw BizError.shape() }
        var cnt: [Key: Int] = [:]
        for row in errors {
            if !M.isDig(row[2]) { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badErrorList) }
            cnt[key(normNum(row[2])), default: 0] += 1
        }
        let keys = cnt.keys.sorted { $0.count != $1.count ? $0.count < $1.count : keyLess($0, $1) }
        return keys.map { k in
            let ks = keyStr(k)
            let name = k.count <= 9 ? ValidateCore.reason(M.atoi(ks)) : ""
            return [ks, name, String(cnt[k]!)]
        }
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_SUMMARY, [errors])
        }
    }

    public static func findDuplicates(_ table: [[String]], _ keys: [String], _ options: String) throws -> [[String]] { do {
        let o = try M.parseOpts(options, ["header", "fold", "skip_blank"])
        let header = try M.optInt(o, "header", 0, 1, 0) == 1
        let fold = try M.optInt(o, "fold", 0, 7, 0)
        let skip = try M.optInt(o, "skip_blank", 0, 1, 0) == 1
        let kc = try keyCols(keys)
        var seen: [Key: Int] = [:]
        var out: [[String]] = []
        for row in try dataRows(table, header) {
            let cs = kc.map { M.cell(row.row, $0) }
            if skip && allBlank(cs) { continue }
            let k = tupKey(cs.map { M.foldKey($0, fold) })
            if let first = seen[k] {
                out.append([String(row.n), String(first)] + cs)
            } else {
                seen[k] = row.n
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_FIND_DUPLICATES, [table, keys, options])
        }
    }

    public static func checkRef(_ table: [[String]], _ cols: [String], _ rf: [[String]], _ refcols: [String], _ options: String) throws -> [[String]] { do {
        let o = try M.parseOpts(options, ["header", "ref_header", "fold", "skip_blank"])
        let header = try M.optInt(o, "header", 0, 1, 0) == 1
        let rheader = try M.optInt(o, "ref_header", 0, 1, 0) == 1
        let fold = try M.optInt(o, "fold", 0, 7, 0)
        let skip = try M.optInt(o, "skip_blank", 0, 1, 1) == 1
        let kc = try keyCols(cols)
        let rc = try keyCols(refcols)
        if kc.count != rc.count { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.keyColumnCountMismatch) }
        var keys = Set<Key>()
        for row in try dataRows(rf, rheader) { keys.insert(tupKey(rc.map { M.foldKey(M.cell(row.row, $0), fold) })) }
        var out: [[String]] = []
        for row in try dataRows(table, header) {
            let cs = kc.map { M.cell(row.row, $0) }
            if skip && allBlank(cs) { continue }
            if !keys.contains(tupKey(cs.map { M.foldKey($0, fold) })) {
                out.append([String(row.n), joinInts(kc, "+"), "191", ValidateCore.reason(191), cs.joined(separator: ",")])
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_CHECK_REF, [table, cols, rf, refcols, options])
        }
    }

    public static func checkRows(_ table: [[String]], _ rr: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try M.parseOpts(options, ["header", "trim"])
        let header = try M.optInt(o, "header", 0, 1, 0) == 1
        let trim = try M.optInt(o, "trim", 0, 1, 0) == 1
        let rrules = try prepRowRules(rr)
        var out: [[String]] = []
        for row in try dataRows(table, header) {
            for rl in rrules {
                let vals = rl.cols.map { c -> String in
                    let v = M.cell(row.row, c)
                    return trim ? M.strip(v) : v
                }
                func emit(_ code: Int) {
                    out.append([String(row.n), joinInts(rl.cols, "+"), String(code), ValidateCore.reason(code), vals.joined(separator: ",")])
                }
                let k = rl.kind
                if ["le", "lt", "eq", "ne"].contains(where: { same($0, k) }) {
                    let a = vals[0], b = vals[1]
                    if M.strip(cps(a)).isEmpty || M.strip(cps(b)).isEmpty { continue }
                    guard let x = readCmp(a, rl.extra), let y = readCmp(b, rl.extra) else {
                        emit(185)
                        continue
                    }
                    let c = cmpVals(x, y, rl.extra)
                    let bad: Bool
                    let code: Int
                    if same(k, "le") { (bad, code) = (c > 0, 181) } else if same(k, "lt") { (bad, code) = (c >= 0, 182) }
                    else if same(k, "eq") { (bad, code) = (c != 0, 183) } else { (bad, code) = (c == 0, 184) }
                    if bad { emit(code) }
                } else if same(k, "sumeq") {
                    if M.strip(cps(vals[0])).isEmpty { continue }
                    var tot: Mg.Dec
                    var parts: [Mg.Dec] = []
                    do {
                        tot = try M.readNumber(vals[0], 0)
                        for v in vals[1...] where !M.strip(cps(v)).isEmpty { parts.append(try M.readNumber(v, 0)) }
                    } catch {
                        emit(185)
                        continue
                    }
                    parts.append(Mg.Dec(v: .zero, s: 0))
                    let (s, sc) = try M.sumScaled(parts, false)
                    if M.decCmp(tot, Mg.Dec(v: s, s: sc)) != 0 { emit(186) }
                } else if same(k, "prodeq") {
                    if vals.contains(where: { M.strip(cps($0)).isEmpty }) { continue }
                    let tot: Mg.Dec, a: Mg.Dec, b: Mg.Dec
                    do {
                        tot = try M.readNumber(vals[0], 0)
                        a = try M.readNumber(vals[1], 0)
                        b = try M.readNumber(vals[2], 0)
                    } catch {
                        emit(185)
                        continue
                    }
                    if M.decCmp(tot, Mg.Dec(v: a.v * b.v, s: a.s + b.s)) != 0 { emit(187) }
                } else if same(k, "reqif") {
                    if same(vals[0], rl.extra) && M.strip(cps(vals[1])).isEmpty { emit(188) }
                } else {
                    if allBlank(vals) { emit(189) }
                }
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_CHECK_ROWS, [table, rr, options])
        }
    }

    public static func checkSum(_ detail: [[String]], _ totals: [[String]], _ spec: String) throws -> [[String]] { do {
        let o = try M.parseOpts(spec, ["key", "value", "tkey", "tvalue", "header", "total_header", "trim"], ["key", "value", "tkey", "tvalue"])
        var cs: [Int] = []
        for name in ["key", "value", "tkey", "tvalue"] {
            let v = o.get(name) ?? ""
            if !colOk(v) { throw BizError.invalid(at: name, "", errorCode: ValidateErrorCodes.badSumColumn) }
            cs.append(M.atoi(v))
        }
        let (kcol, vcol, tkcol, tvcol) = (cs[0], cs[1], cs[2], cs[3])
        let h = try M.optInt(o, "header", 0, 1, 0) == 1
        let th = try M.optInt(o, "total_header", 0, 1, 0) == 1
        let trim = try M.optInt(o, "trim", 0, 1, 0) == 1
        func keyOf(_ row: [String], _ c: Int) -> String {
            let v = M.cell(row, c)
            return trim ? M.strip(v) : v
        }
        var sums: [Key: [Mg.Dec]] = [:]
        var badRows: [Int] = []
        let detailRows = try dataRows(detail, h)
        for row in detailRows {
            let k = key(keyOf(row.row, kcol))
            let v = M.cell(row.row, vcol)
            if sums[k] == nil { sums[k] = [] }
            if M.strip(cps(v)).isEmpty { continue }
            if let d = try? M.readNumber(v, 0) { sums[k]!.append(d) } else { badRows.append(row.n) }
        }
        var out203: [[String]] = []
        for ri in badRows { out203.append([String(ri), String(vcol), "203", ValidateCore.reason(203), M.cell(detail[ri - 1], vcol)]) }
        var tkeys = Set<Key>()
        var e201: [[String]] = [], t203: [[String]] = []
        for row in try dataRows(totals, th) {
            let k = key(keyOf(row.row, tkcol))
            tkeys.insert(k)
            let tv = M.cell(row.row, tvcol)
            if M.strip(cps(tv)).isEmpty { continue }
            guard let t = try? M.readNumber(tv, 0) else {
                t203.append([String(row.n), String(tvcol), "203", ValidateCore.reason(203), tv])
                continue
            }
            var parts = sums[k] ?? []
            parts.append(Mg.Dec(v: .zero, s: 0))
            let (s, sc) = try M.sumScaled(parts, false)
            if M.decCmp(t, Mg.Dec(v: s, s: sc)) != 0 {
                e201.append([String(row.n), String(tvcol), "201", ValidateCore.reason(201), tv + "/" + M.fmtDec(s, sc)])
            }
        }
        var e202: [[String]] = []
        for row in detailRows where !tkeys.contains(key(keyOf(row.row, kcol))) {
            e202.append([String(row.n), String(kcol), "202", ValidateCore.reason(202), M.cell(row.row, kcol)])
        }
        return e201 + e202 + out203 + t203
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_TABLE_CHECK_SUM, [detail, totals, spec])
        }
    }
}
