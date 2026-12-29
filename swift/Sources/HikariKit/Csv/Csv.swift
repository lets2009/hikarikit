// CSV・TSV（csv.*）。文字はコードポイントで扱う。

enum CsvCore {
    /// Excel の列の数（XFD）
    static let maxCol = 16384
    /// Excel の行の数
    static let maxRow = 1_048_576
    static let maxRecords = 1_000_000
    static let bom = Unicode.Scalar(0xFEFF)!
    static let delims: [Unicode.Scalar] = [",", "\t", ";", "|"]
    static let newlines: [Cps] = [cps("\r\n"), cps("\n"), cps("\r")]

    static func delimOf(_ d: Int) throws -> Unicode.Scalar {
        if d < 0 || d > 3 { throw BizError.invalid("区切りの番号が不正です", errorCode: ComErrorCodes.badEnum) }
        return delims[d]
    }

    static func isDigits(_ t: ArraySlice<Unicode.Scalar>) -> Bool { t.isAsciiDigits }

    static func isPlainNumber(_ s: Cps) -> Bool {
        var t = s[...]
        if t.first == "-" { t = t.dropFirst() }
        if t.isEmpty { return false }
        if let i = t.firstIndex(of: ".") {
            return isDigits(t[t.startIndex..<i]) && isDigits(t[(i + 1)...])
        }
        return isDigits(t)
    }

    static func quote(_ s: Cps, _ d: Unicode.Scalar, _ mode: Int) throws -> Cps {
        if mode < 0 || mode > 2 { throw BizError.invalid("引用の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        var need = s.contains(where: { $0 == d || $0 == "\"" || $0 == "\r" || $0 == "\n" })
        if mode == 1 {
            need = true
        } else if mode == 2 {
            need = need || !(s.isEmpty || isPlainNumber(s))
        }
        if need {
            var out: Cps = ["\""]
            for c in s {
                out.append(c)
                if c == "\"" { out.append("\"") }
            }
            out.append("\"")
            return out
        }
        return s
    }

    static func parseRecords(_ text: ArraySlice<Unicode.Scalar>, _ d: Unicode.Scalar) throws -> [[String]] {
        let t = Array(text)
        var recs: [[String]] = []
        var i = 0
        let n = t.count
        while i < n {
            var row: [String] = []
            while true {
                if i < n && t[i] == "\"" {
                    i += 1
                    var buf: Cps = []
                    while true {
                        if i >= n { throw BizError.parse("引用符が閉じていません", errorCode: CsvErrorCodes.unclosedQuote) }
                        let c = t[i]
                        if c == "\"" {
                            if i + 1 < n && t[i + 1] == "\"" {
                                buf.append("\"")
                                i += 2
                                continue
                            }
                            i += 1
                            break
                        }
                        buf.append(c)
                        i += 1
                    }
                    row.append(str(buf))
                    if i < n && t[i] != d && t[i] != "\r" && t[i] != "\n" {
                        throw BizError.parse("閉じ引用符のあとに余計な文字があります", errorCode: CsvErrorCodes.textAfterQuote)
                    }
                } else {
                    var j = i
                    while j < n && t[j] != d && t[j] != "\r" && t[j] != "\n" { j += 1 }
                    row.append(str(t[i..<j]))
                    i = j
                }
                if i < n && t[i] == d {
                    i += 1
                    if i >= n {
                        row.append("")
                        break
                    }
                    continue
                }
                break
            }
            recs.append(row)
            if recs.count > maxRecords { throw BizError.range("行が多すぎます", errorCode: CsvErrorCodes.tooManyRecords) }
            if i < n {
                if t[i] == "\r" {
                    i += (i + 1 < n && t[i + 1] == "\n") ? 2 : 1
                } else {
                    i += 1
                }
            }
        }
        return recs
    }

    static func sheetParse(_ text: String, _ delim: Int, _ dropBom: Bool) throws -> [[String]] {
        let d = try delimOf(delim)
        var rs = cps(text)[...]
        if dropBom && rs.first == bom { rs = rs.dropFirst() }
        return try parseRecords(rs, d)
    }

    static func quoteRow(_ row: [String], _ d: Unicode.Scalar, _ mode: Int) throws -> Cps {
        var out: Cps = []
        for (i, c) in row.enumerated() {
            if i > 0 { out.append(d) }
            out.append(contentsOf: try quote(cps(c), d, mode))
        }
        return out
    }
}

public enum CsvLine {
    private typealias C = CsvCore

    public static func quoteField(_ s: String, _ delim: Int, _ mode: Int) throws -> String { do {
        return str(try C.quote(cps(s), try C.delimOf(delim), mode))
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_LINE_QUOTE_FIELD, [s, delim, mode])
        }
    }

    public static func neutralizeFormula(_ s: String, _ allowNumbers: Bool) throws -> String {
        let u = cps(s)
        if let f = u.first, ["=", "+", "-", "@", "\t", "\r"].contains(f) {
            if allowNumbers && C.isPlainNumber(u) { return s }
            return "'" + s
        }
        return s
    }

    public static func parseRecord(_ text: String, _ delim: Int) throws -> [[String]] { do {
        let d = try C.delimOf(delim)
        let recs = try C.parseRecords(cps(text)[...], d)
        if recs.count != 1 { throw BizError.parse("1 件ではありません", errorCode: CsvErrorCodes.notOneRecord) }
        return recs
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_LINE_PARSE_RECORD, [text, delim])
        }
    }

    public static func formatRecord(_ table: [[String]], _ delim: Int, _ mode: Int) throws -> String { do {
        let d = try C.delimOf(delim)
        if table.count != 1 { throw BizError.invalid("1 行ではありません", errorCode: CsvErrorCodes.notOneRow) }
        return str(try C.quoteRow(table[0], d, mode))
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_LINE_FORMAT_RECORD, [table, delim, mode])
        }
    }
}

public enum CsvSheet {
    private typealias C = CsvCore

    public static func parse(_ text: String, _ delim: Int, _ dropBom: Bool) throws -> [[String]] { do {
        return try C.sheetParse(text, delim, dropBom)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_PARSE, [text, delim, dropBom])
        }
    }

    public static func format(_ table: [[String]], _ delim: Int, _ newline: Int, _ mode: Int, _ flags: Int) throws -> String { do {
        let d = try C.delimOf(delim)
        if newline < 0 || newline > 2 { throw BizError.invalid("改行の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        if flags < 0 || flags > 3 { throw BizError.invalid("flags が不正です", errorCode: CsvErrorCodes.badFlags) }
        let nl = C.newlines[newline]
        var body: Cps = []
        for (i, row) in table.enumerated() {
            if i > 0 { body.append(contentsOf: nl) }
            body.append(contentsOf: try C.quoteRow(row, d, mode))
        }
        if flags & 2 != 0 && !table.isEmpty { body.append(contentsOf: nl) }
        if flags & 1 != 0 { return str([C.bom] + body) }
        return str(body)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_FORMAT, [table, delim, newline, mode, flags])
        }
    }

    public static func detectDelimiter(_ text: String) throws -> Int {
        var rs = cps(text)[...]
        if rs.first == C.bom { rs = rs.dropFirst() }
        let t = Array(rs)
        var counts = [0, 0, 0, 0]
        var inq = false
        var i = 0
        while i < t.count {
            let c = t[i]
            if c == "\"" {
                if inq && i + 1 < t.count && t[i + 1] == "\"" {
                    i += 2
                    continue
                }
                inq.toggle()
            } else if !inq {
                if c == "\r" || c == "\n" {
                    if counts.contains(where: { $0 > 0 }) { break }
                } else {
                    for (k, dc) in C.delims.enumerated() where c == dc { counts[k] += 1 }
                }
            }
            i += 1
        }
        var best = 0
        var bc = counts[0]
        for k in 1..<4 where counts[k] > bc {
            best = k
            bc = counts[k]
        }
        return best
    }

    public static func recordCount(_ text: String, _ delim: Int) throws -> Int { do { return try C.sheetParse(text, delim, true).count
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_RECORD_COUNT, [text, delim])
        }
    }

    private static func columnCountsOf(_ text: String, _ delim: Int) throws -> [Int] {
        try C.sheetParse(text, delim, true).map { $0.count }
    }

    public static func columnCounts(_ text: String, _ delim: Int) throws -> [Int] { do { return try columnCountsOf(text, delim)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_COLUMN_COUNTS, [text, delim])
        }
    }

    public static func checkColumns(_ text: String, _ delim: Int, _ expected: Int) throws -> Int { do {
        if expected < 0 { throw BizError.invalid("項目の数が負です", errorCode: CsvErrorCodes.negativeColumnCount) }
        let counts = try columnCountsOf(text, delim)
        if counts.isEmpty { return 0 }
        let want = expected != 0 ? expected : counts[0]
        for (i, c) in counts.enumerated() where c != want { return i + 1 }
        return 0
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_CHECK_COLUMNS, [text, delim, expected])
        }
    }

    public static func getCell(_ text: String, _ delim: Int, _ row: Int, _ col: Int) throws -> String? { do {
        if row < 1 || col < 1 { throw BizError.invalid("行・列は 1 以上です", errorCode: CsvErrorCodes.rowColTooSmall) }
        let recs = try C.sheetParse(text, delim, true)
        if row > recs.count || col > recs[row - 1].count { return nil }
        return recs[row - 1][col - 1]
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_SHEET_GET_CELL, [text, delim, row, col])
        }
    }
}

public enum CsvCell {
    private typealias C = CsvCore

    private static func colNum(_ letters: Cps) throws -> Int {
        var v = 0
        for c in letters {
            let up = (c.value >= 0x61 && c.value <= 0x7A) ? c.value - 32 : c.value
            v = v * 26 + Int(up) - 64
            if v > C.maxCol { throw BizError.range("列が XFD を超えています", errorCode: CsvErrorCodes.columnBeyondXfd) }
        }
        return v
    }

    private static func isLetters(_ s: Cps) -> Bool { !s.isEmpty && s.allSatisfy { isAlpha($0) } }

    private static func isAlpha(_ c: Unicode.Scalar) -> Bool { (c.value >= 0x41 && c.value <= 0x5A) || (c.value >= 0x61 && c.value <= 0x7A) }

    private static func colName(_ n: Int) throws -> String {
        if n < 1 { throw BizError.invalid("列番号は 1 以上です", errorCode: CsvErrorCodes.columnNumberTooSmall) }
        if n > C.maxCol { throw BizError.range("列番号が 16384 を超えています", errorCode: CsvErrorCodes.columnBeyondXfd) }
        var out: Cps = []
        var k = n
        while k > 0 {
            let r = (k - 1) % 26
            k = (k - 1) / 26
            out.append(Unicode.Scalar(UInt8(65 + r)))
        }
        return str(out.reversed())
    }

    private static func refOf(_ s: String) throws -> (Int, Int) {
        let rs = cps(s)
        var i = 0
        if rs.first == "$" { i = 1 }
        var j = i
        while j < rs.count && isAlpha(rs[j]) { j += 1 }
        let letters = Array(rs[i..<j])
        if letters.isEmpty { throw BizError.invalid("列の英字がありません", errorCode: CsvErrorCodes.badColumnName) }
        if j < rs.count && rs[j] == "$" { j += 1 }
        let dg = Array(rs[j...])
        if dg.isEmpty || !dg.isAsciiDigits || dg[0] == "0" { throw BizError.invalid("行番号が不正です", errorCode: CsvErrorCodes.badRowNumber) }
        let col = try colNum(letters)
        if dg.count > 7 { throw BizError.range("行が 1048576 を超えています", errorCode: CsvErrorCodes.rowBeyondLimit) }
        let row = dg.atoi
        if row > C.maxRow { throw BizError.range("行が 1048576 を超えています", errorCode: CsvErrorCodes.rowBeyondLimit) }
        return (col, row)
    }

    public static func columnToNumber(_ letters: String) throws -> Int { do {
        let u = cps(letters)
        if !isLetters(u) { throw BizError.invalid("列名ではありません", errorCode: CsvErrorCodes.badColumnName) }
        return try colNum(u)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_CELL_COLUMN_TO_NUMBER, [letters])
        }
    }

    public static func numberToColumn(_ n: Int) throws -> String { do { return try colName(n)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_CELL_NUMBER_TO_COLUMN, [n])
        }
    }

    public static func parseRef(_ reference: String) throws -> [Int] { do {
        let (c, r) = try refOf(reference)
        return [c, r]
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_CELL_PARSE_REF, [reference])
        }
    }

    public static func formatRef(_ col: Int, _ row: Int, _ absolute: Int) throws -> String { do {
        if absolute < 0 || absolute > 3 { throw BizError.invalid("絶対参照の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let name = try colName(col)
        if row < 1 { throw BizError.invalid("行番号は 1 以上です", errorCode: CsvErrorCodes.badRowNumber) }
        if row > C.maxRow { throw BizError.range("行が 1048576 を超えています", errorCode: CsvErrorCodes.rowBeyondLimit) }
        let ca = (absolute == 1 || absolute == 2) ? "$" : ""
        let ra = (absolute == 1 || absolute == 3) ? "$" : ""
        return ca + name + ra + String(row)
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_CELL_FORMAT_REF, [col, row, absolute])
        }
    }

    public static func parseRange(_ reference: String) throws -> [Int] { do {
        let u = cps(reference)
        if u.filter({ $0 == ":" }).count > 1 { throw BizError.invalid("範囲の書き方が不正です", errorCode: CsvErrorCodes.badRange) }
        let a: String
        let b: String
        if let i = u.firstIndex(of: ":") {
            a = str(u[..<i])
            b = str(u[(i + 1)...])
        } else {
            a = reference
            b = reference
        }
        let (c1, r1) = try refOf(a)
        let (c2, r2) = try refOf(b)
        return [min(c1, c2), min(r1, r2), max(c1, c2), max(r1, r2)]
        } catch let lookError {
            throw lookAt(lookError, CsvErrorCodes.LOOK_CELL_PARSE_RANGE, [reference])
        }
    }
}
