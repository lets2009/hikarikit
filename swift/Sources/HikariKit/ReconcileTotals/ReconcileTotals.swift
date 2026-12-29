// 移行の照合（reconcile_totals.total.*）。件数・合計・ハッシュで、前と後の表が同じか確かめる。

public enum ReconcileTotals {
    private typealias M = Mg
    typealias Digest = [UInt8]

    private static func enc(_ c: String) -> [UInt8] { Array("\(c.utf8.count):".utf8) + Array(c.utf8) }

    private static func cellDigest(_ c: String) -> Digest { Sha256.hash([0x43] + enc(c)) }

    private static func rowDigest(_ cells: [String]) -> Digest {
        var b = Array("R\(cells.count);".utf8)
        for c in cells { b.append(contentsOf: enc(c)) }
        return Sha256.hash(b)
    }

    /// 集合のハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの数として足す（あふれは捨てる）
    private static func setHash(_ ds: [Digest]) -> String {
        var hi: UInt64 = 0
        var lo: UInt64 = 0
        for d in ds {
            var h: UInt64 = 0
            var l: UInt64 = 0
            for i in 0..<8 { h = h << 8 | UInt64(d[i]) }
            for i in 8..<16 { l = l << 8 | UInt64(d[i]) }
            let (nl, ov) = lo.addingReportingOverflow(l)
            lo = nl
            hi = hi &+ h &+ (ov ? 1 : 0)
        }
        return hex16(hi) + hex16(lo)
    }

    private static func hex16(_ v: UInt64) -> String {
        let s = String(v, radix: 16)
        return String(repeating: "0", count: 16 - s.utf8.count) + s
    }

    private static func orderedHash(_ ds: [Digest]) -> String {
        var all: [UInt8] = []
        all.reserveCapacity(ds.count * 32)
        for d in ds { all.append(contentsOf: d) }
        return Sha256.hex(Array(Sha256.hash(all)[0..<16]))
    }

    private static func normCell(_ c0: String, _ trim: Bool, _ num: Bool) throws -> String {
        let c = trim ? M.strip(c0) : c0
        if num {
            if M.strip(c).isEmpty { return "" }
            let d = try M.readNumber(c, 2)
            return M.fmtDec(d.v, d.s)
        }
        return c
    }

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

    private static func colNorm(_ rows: [Row], _ col: Int, _ trim: Bool, _ num: Bool) throws -> [String] {
        var out: [String] = []
        for r in rows {
            do { out.append(try normCell(M.cell(r.row, col), trim, num)) } catch { throw M.at(error, String(r.n)) }
        }
        return out
    }

    private static func colOpts(_ options: String) throws -> (Bool, Bool, Bool) {
        let o = try M.parseOpts(options, ["header", "trim", "num"])
        return (try M.optInt(o, "header", 0, 1, 0) == 1, try M.optInt(o, "trim", 0, 1, 0) == 1, try M.optInt(o, "num", 0, 1, 0) == 1)
    }

    private struct RowOpt {
        var header: Bool
        var trim: Bool
        var num: [Int]
        var cols: [Int]?
    }

    private static func rowOpts(_ options: String, _ allowed: [String]) throws -> RowOpt {
        let o = try M.parseOpts(options, allowed)
        return RowOpt(header: try M.optInt(o, "header", 0, 1, 0) == 1, trim: try M.optInt(o, "trim", 0, 1, 0) == 1,
                      num: try M.optCols(o, "num", M.maxCols) ?? [], cols: try M.optCols(o, "cols", M.maxCols))
    }

    private static let rowAllowed = ["header", "trim", "num", "cols"]

    private static func rowCells(_ row: [String], _ cols: [Int]?, _ ncolsAll: Int, _ trim: Bool, _ num: [Int], _ ri: Int) throws -> [String] {
        let cs = cols ?? (ncolsAll >= 1 ? Array(1...ncolsAll) : [])
        var out: [String] = []
        for (p, c) in cs.enumerated() {
            do { out.append(try normCell(M.cell(row, c), trim, num.contains(p + 1))) } catch { throw M.at(error, "\(ri):\(c)") }
        }
        return out
    }

    private static func digests(_ table: [[String]], _ h: Bool, _ t: Bool, _ num: [Int], _ cols: [Int]?) throws -> [Digest] {
        let rows = try dataRows(table, h)
        let w = M.width(table)
        return try rows.map { rowDigest(try rowCells($0.row, cols, w, t, num, $0.n)) }
    }

    private static func readColNums(_ rows: [Row], _ col: Int, _ blankMode: Int) throws -> [Mg.Dec] {
        var vals: [Mg.Dec] = []
        for r in rows {
            let c = M.cell(r.row, col)
            if M.strip(c).isEmpty {
                if blankMode == 1 { throw BizError.invalid(at: String(r.n), "", errorCode: ReconcileTotalsErrorCodes.blankNumber) }
                continue
            }
            do { vals.append(try M.readNumber(c, 0)) } catch { throw M.at(error, String(r.n)) }
        }
        return vals
    }

    private static let ctKinds = ["sum", "hash", "ordhash", "nonblank", "blank", "distinct"]

    private static func parseCtSpec(_ text: String) throws -> ([(Int, String)], String?) {
        let o = try M.parseOpts(text, ["cols", "table"])
        var items: [(Int, String)] = []
        if let v = o.get("cols") {
            let parts = cps(v).splitBy(cps(","))
            if parts.count > M.maxCols { throw BizError.invalid(at: "cols", "", errorCode: ReconcileTotalsErrorCodes.badControlSpec) }
            for p in parts {
                let c: Cps
                let k: Cps
                if let i = p.firstIndex(of: ":") {
                    c = Array(p[..<i])
                    k = Array(p[(i + 1)...])
                } else {
                    c = p
                    k = []
                }
                let ks = str(k)
                let ok = c.isAsciiDigits && c.count <= 4 && c[0] != "0" && c.atoi <= M.maxCols && ctKinds.contains(where: { same($0, ks) })
                if !ok { throw BizError.invalid(at: "cols", "", errorCode: ReconcileTotalsErrorCodes.badControlSpec) }
                items.append((c.atoi, ks))
            }
        }
        let tk = o.get("table")
        if let t = tk, !same(t, "hash") && !same(t, "ordhash") { throw BizError.invalid(at: "table", "", errorCode: ReconcileTotalsErrorCodes.badControlSpec) }
        return (items, tk)
    }

    public static func sha256Hex(_ t: String) throws -> String { Sha256.hex(Sha256.hash(Array(t.utf8))) }

    private static func colDigests(_ vals: [String]) -> [Digest] { vals.map { cellDigest($0) } }

    public static func columnHash(_ table: [[String]], _ col: Int, _ options: String) throws -> String { do {
        _ = try M.needCol(col)
        let (h, t, n) = try colOpts(options)
        return setHash(colDigests(try colNorm(try dataRows(table, h), col, t, n)))
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH, [table, col, options])
        }
    }

    public static func columnHashOrdered(_ table: [[String]], _ col: Int, _ options: String) throws -> String { do {
        _ = try M.needCol(col)
        let (h, t, n) = try colOpts(options)
        return orderedHash(colDigests(try colNorm(try dataRows(table, h), col, t, n)))
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH_ORDERED, [table, col, options])
        }
    }

    public static func rowHash(_ cells: [String], _ options: String) throws -> String { do {
        let o = try M.parseOpts(options, ["trim", "num"])
        let t = try M.optInt(o, "trim", 0, 1, 0) == 1
        let num = try M.optCols(o, "num", M.maxCols) ?? []
        if cells.count > M.maxCols { throw BizError.range(errorCode: ReconcileTotalsErrorCodes.rowTooWide) }
        let d = rowDigest(try rowCells(cells, nil, cells.count, t, num, 1))
        return String(Sha256.hex(d).prefix(32))
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_ROW_HASH, [cells, options])
        }
    }

    public static func tableHash(_ table: [[String]], _ options: String) throws -> String { do {
        let ro = try rowOpts(options, rowAllowed)
        return setHash(try digests(table, ro.header, ro.trim, ro.num, ro.cols))
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH, [table, options])
        }
    }

    public static func tableHashOrdered(_ table: [[String]], _ options: String) throws -> String { do {
        let ro = try rowOpts(options, rowAllowed)
        return orderedHash(try digests(table, ro.header, ro.trim, ro.num, ro.cols))
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH_ORDERED, [table, options])
        }
    }

    public static func columnSum(_ table: [[String]], _ col: Int, _ options: String) throws -> String { do {
        _ = try M.needCol(col)
        let o = try M.parseOpts(options, ["header", "blank"])
        let h = try M.optInt(o, "header", 0, 1, 0) == 1
        let b = try M.optInt(o, "blank", 0, 1, 0)
        let (t, s) = try M.sumScaled(try readColNums(try dataRows(table, h), col, b), true)
        return M.fmtDec(t, s)
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_SUM, [table, col, options])
        }
    }

    public static func groupTotals(_ table: [[String]], _ kcol: Int, _ vcol: Int, _ options: String) throws -> [[String]] { do {
        _ = try M.needCol(kcol)
        _ = try M.needCol(vcol)
        let o = try M.parseOpts(options, ["header", "trim"])
        let h = try M.optInt(o, "header", 0, 1, 0) == 1
        let tr = try M.optInt(o, "trim", 0, 1, 0) == 1
        let rows = try dataRows(table, h)
        var groups: [Key: (Int, [Mg.Dec])] = [:]
        var allv: [Mg.Dec] = []
        for row in rows {
            var k = M.cell(row.row, kcol)
            if tr { k = M.strip(k) }
            var g = groups[key(k)] ?? (0, [])
            g.0 += 1
            let c = M.cell(row.row, vcol)
            if !M.strip(c).isEmpty {
                let v: Mg.Dec
                do { v = try M.readNumber(c, 0) } catch { throw M.at(error, String(row.n)) }
                g.1.append(v)
                allv.append(v)
            }
            groups[key(k)] = g
        }
        let sc = allv.map { $0.s }.max() ?? 0
        if sc > M.maxScaleSum { throw BizError.range(errorCode: MigrateErrorCodes.scaleTooLarge) }
        var out: [[String]] = []
        for k in groups.keys.sorted(by: keyLess) {
            let (n, vs) = groups[k]!
            let (tot, _) = try M.sumScaled(vs + [Mg.Dec(v: .zero, s: sc)], true)
            out.append([keyStr(k), String(n), M.fmtDec(tot, sc)])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_GROUP_TOTALS, [table, kcol, vcol, options])
        }
    }

    public static func controlTotals(_ table: [[String]], _ spec: String, _ options: String) throws -> [[String]] { do {
        let (items, tk) = try parseCtSpec(spec)
        let ro = try rowOpts(options, ["header", "trim", "num"])
        let rows = try dataRows(table, ro.header)
        var out: [[String]] = [["0", "rows", String(rows.count)]]
        for (col, k) in items {
            let cs = String(col)
            if same(k, "sum") {
                let (ts, sc) = try M.sumScaled(try readColNums(rows, col, 0), true)
                out.append([cs, k, M.fmtDec(ts, sc)])
                continue
            }
            let vals = try colNorm(rows, col, ro.trim, ro.num.contains(col))
            let v: String
            if same(k, "hash") {
                v = setHash(colDigests(vals))
            } else if same(k, "ordhash") {
                v = orderedHash(colDigests(vals))
            } else if same(k, "nonblank") {
                v = String(vals.filter { !M.strip($0).isEmpty }.count)
            } else if same(k, "blank") {
                v = String(vals.filter { M.strip($0).isEmpty }.count)
            } else {
                v = String(Set(vals.filter { !M.strip($0).isEmpty }.map { key($0) }).count)
            }
            out.append([cs, k, v])
        }
        if let tk = tk {
            let ds = try digests(table, ro.header, ro.trim, ro.num, nil)
            out.append(["0", "table" + tk, same(tk, "hash") ? setHash(ds) : orderedHash(ds)])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_CONTROL_TOTALS, [table, spec, options])
        }
    }

    private struct TotKey: Hashable {
        var n: Key
        var kind: Key
    }

    private static func normNum(_ s: String) -> String {
        var u = Array(s.utf8)
        var k = 0
        while k < u.count && u[k] == 0x30 { k += 1 }
        u = Array(u[k...])
        return u.isEmpty ? "0" : String(decoding: u, as: UTF8.self)
    }

    private static func totLess(_ a: TotKey, _ b: TotKey) -> Bool {
        if a.n.count != b.n.count { return a.n.count < b.n.count }
        if a.n != b.n { return keyLess(a.n, b.n) }
        return keyLess(a.kind, b.kind)
    }

    public static func compareTotals(_ a: [[String]], _ b: [[String]]) throws -> [[String]] { do {
        for row in a + b where row.count != 3 { throw BizError.shape() }
        for row in a + b where !M.isDig(row[0]) { throw BizError.invalid("不正な値です", errorCode: ReconcileTotalsErrorCodes.badTotalColumn) }
        var da: [TotKey: String] = [:]
        var db: [TotKey: String] = [:]
        for row in a { da[TotKey(n: key(normNum(row[0])), kind: key(row[1]))] = row[2] }
        for row in b { db[TotKey(n: key(normNum(row[0])), kind: key(row[1]))] = row[2] }
        var keys = Array(da.keys)
        for k in db.keys where da[k] == nil { keys.append(k) }
        keys.sort(by: totLess)
        var out: [[String]] = []
        for k in keys {
            let nS = keyStr(k.n), kindS = keyStr(k.kind)
            switch (da[k], db[k]) {
            case let (x?, y?):
                var same_ = same(x, y)
                if !same_ && same(kindS, "sum") {
                    if let p = try? M.readNumber(x, 0), let q = try? M.readNumber(y, 0) { same_ = M.decCmp(p, q) == 0 } else { same_ = false }
                }
                out.append([nS, kindS, x, y, same_ ? "OK" : "NG"])
            case let (x?, nil): out.append([nS, kindS, x, "", "前のみ"])
            case let (nil, y?): out.append([nS, kindS, "", y, "後のみ"])
            default: break
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_COMPARE_TOTALS, [a, b])
        }
    }

    private struct RowHash {
        var n: Int
        var hex: String
    }

    public static func unmatchedRows(_ before: [[String]], _ after: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try M.parseOpts(options, ["header", "trim", "num", "cols", "cols_b"])
        let h = try M.optInt(o, "header", 0, 1, 0) == 1
        let t = try M.optInt(o, "trim", 0, 1, 0) == 1
        let num = try M.optCols(o, "num", M.maxCols) ?? []
        let ca = try M.optCols(o, "cols", M.maxCols)
        var cb = try M.optCols(o, "cols_b", M.maxCols)
        if cb == nil { cb = ca }
        func digs(_ table: [[String]], _ cols: [Int]?) throws -> [RowHash] {
            let w = M.width(table)
            var out: [RowHash] = []
            for row in try dataRows(table, h) {
                let d = rowDigest(try rowCells(row.row, cols, w, t, num, row.n))
                out.append(RowHash(n: row.n, hex: String(Sha256.hex(d).prefix(32))))
            }
            return out
        }
        let da = try digs(before, ca)
        let db = try digs(after, cb)
        func less(_ x: RowHash, _ y: RowHash) -> Bool { x.hex != y.hex ? keyLess(key(x.hex), key(y.hex)) : x.n < y.n }
        let sa = da.sorted(by: less)
        let sb = db.sorted(by: less)
        var i = 0, j = 0
        var ua: [RowHash] = [], ub: [RowHash] = []
        while i < sa.count && j < sb.count {
            if sa[i].hex == sb[j].hex {
                i += 1
                j += 1
            } else if keyLess(key(sa[i].hex), key(sb[j].hex)) {
                ua.append(sa[i])
                i += 1
            } else {
                ub.append(sb[j])
                j += 1
            }
        }
        ua.append(contentsOf: sa[i...])
        ub.append(contentsOf: sb[j...])
        func byN(_ x: RowHash, _ y: RowHash) -> Bool { x.n != y.n ? x.n < y.n : keyLess(key(x.hex), key(y.hex)) }
        ua.sort(by: byN)
        ub.sort(by: byN)
        return ua.map { ["前", String($0.n), $0.hex] } + ub.map { ["後", String($0.n), $0.hex] }
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_UNMATCHED_ROWS, [before, after, options])
        }
    }

    public static func blockHashes(_ table: [[String]], _ size: Int, _ options: String) throws -> [[String]] { do {
        if size < 1 { throw BizError.invalid("不正な値です", errorCode: ReconcileTotalsErrorCodes.badBlockSize) }
        if size > M.maxLen * 10 { throw BizError.range(errorCode: ReconcileTotalsErrorCodes.blockSizeTooLarge) }
        let ro = try rowOpts(options, rowAllowed)
        let rows = try dataRows(table, ro.header)
        let w = M.width(table)
        var out: [[String]] = []
        var s = 0
        while s < rows.count {
            let e = min(s + size, rows.count)
            let blk = rows[s..<e]
            var ds: [Digest] = []
            for row in blk { ds.append(rowDigest(try rowCells(row.row, ro.cols, w, ro.trim, ro.num, row.n))) }
            out.append([String(blk.first!.n), String(blk.last!.n), orderedHash(ds)])
            s += size
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, ReconcileTotalsErrorCodes.LOOK_TOTAL_BLOCK_HASHES, [table, size, options])
        }
    }
}
