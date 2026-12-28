// データ移行の共通の部品（内部用）: 表・セルの取り出し、オプションの読み取り、数の読み取り、場所つきのエラー。
// codemap・reconcile_totals・delta・validate も使う。

enum Mg {
    static let maxRows = 2_000_000
    static let maxCols = 1000
    static let maxLen = 1_000_000
    static let maxDigits = 38
    static let maxScaleSum = 9
    static let maxList = 1_000_000

    static func i63() -> Big { Big(Int.max) }

    // ---------------------------------------------------------------- エラー
    /// どのエラーの型でも、エラー番号（`errorCode`）を取り出す。無ければ nil
    static func errorCodeOf(_ e: Error) -> String? {
        for c in Mirror(reflecting: e).children where c.label == "errorCode" {
            if let v = c.value as? String? { return v }
        }
        return nil
    }

    /// 場所つきのエラーにする。RANGE は場所なしのまま、それ以外は !INVALID@where（!PARSE は元の番号を引き継げないので CELL_UNREADABLE）
    static func at(_ e: Error, _ where_: String) -> BizError {
        let code = errorCodeOf(e)
        if let b = e as? BizError, b.kind == .range { return BizError.range("", errorCode: code) }
        if let d = e as? HikariKitDateError, d.kind == .range { return BizError.range("", errorCode: code) }
        let parse = (e as? BizError)?.kind == .parse || (e as? HikariKitDateError)?.kind == .parse
        return BizError.invalid(at: where_, "", errorCode: parse ? MigrateErrorCodes.cellUnreadable : code)
    }

    static func codeOf(_ e: Error) -> String {
        if let b = e as? BizError { return b.code }
        if let d = e as? HikariKitDateError { return "!" + d.kind.rawValue }
        return "!INVALID"
    }

    /// 他のモジュールのエラーを !INVALID にする
    static func lib<T>(_ f: () throws -> T) throws -> T {
        do { return try f() } catch { throw BizError.invalid("不正な値です", errorCode: errorCodeOf(error)) }
    }

    /// 日付の部品のエラーは種類を変えずに通す
    static func libDate<T>(_ f: () throws -> T) throws -> T {
        do { return try f() } catch let e as HikariKitDateError {
            // 文面の先頭の `[番号] ` は BizError が付け直すので、ここでは外す
            let m = String(e.message.dropFirst(e.errorCode.map { "[\($0)] ".count } ?? 0))
            switch e.kind {
            case .range: throw BizError(.range, m, errorCode: e.errorCode)
            case .invalid: throw BizError(.invalid, m, errorCode: e.errorCode)
            case .parse: throw BizError(.parse, m, errorCode: e.errorCode)
            }
        }
    }

    // ---------------------------------------------------------------- 文字・オプション
    static func isWs(_ c: Unicode.Scalar) -> Bool { c == " " || c == "\t" || c == "\r" || c == "\n" || c.value == 0x3000 }

    static func strip(_ s: Cps) -> Cps {
        var a = 0
        var b = s.count
        while a < b && isWs(s[a]) { a += 1 }
        while b > a && isWs(s[b - 1]) { b -= 1 }
        return Array(s[a..<b])
    }

    static func strip(_ s: String) -> String { str(strip(cps(s))) }

    static func asciiLower(_ s: Cps) -> Cps {
        s.map { ($0.value >= 0x41 && $0.value <= 0x5A) ? Unicode.Scalar($0.value + 32)! : $0 }
    }

    static func asciiUpper(_ s: Cps) -> Cps {
        s.map { ($0.value >= 0x61 && $0.value <= 0x7A) ? Unicode.Scalar($0.value - 32)! : $0 }
    }

    static func isDig(_ s: String) -> Bool { Bz.isAsciiDigits(s.utf8) }

    static func foldKey(_ s0: String, _ flags: Int) -> String {
        var s = cps(s0)
        if flags & 2 != 0 { s = cps(Bz.fullwidthAsciiToHalf(str(s))) }
        if flags & 1 != 0 { s = strip(s) }
        if flags & 4 != 0 { s = asciiLower(s) }
        return str(s)
    }

    static func parseOpts(_ spec: String, _ allowed: [String], _ required: [String] = []) throws -> Spec {
        try Bz.parseSpec(spec, allowed: allowed, required: required)
    }

    static func optInt(_ o: Spec, _ name: String, _ lo: Int, _ hi: Int, _ def: Int?) throws -> Int {
        try Bz.specInt(o, name, lo: lo, hi: hi, default: def)
    }

    static func optCols(_ o: Spec, _ name: String, _ maxn: Int) throws -> [Int]? {
        guard let v = o.get(name) else { return nil }
        return try parseCols(v, name, maxn)
    }

    static func parseCols(_ v: String, _ where_: String, _ maxn: Int) throws -> [Int] {
        let parts = cps(v).splitBy(cps(","))
        if parts.count > maxn { throw BizError.invalid(at: where_, "", errorCode: MigrateErrorCodes.badColumnList) }
        var out: [Int] = []
        for p in parts {
            if !p.isAsciiDigits || p.count > 4 || p[0] == "0" { throw BizError.invalid(at: where_, "", errorCode: MigrateErrorCodes.badColumnList) }
            let n = p.atoi
            if n < 1 || n > maxCols || out.contains(n) { throw BizError.invalid(at: where_, "", errorCode: MigrateErrorCodes.badColumnList) }
            out.append(n)
        }
        return out
    }

    static func atoi(_ s: String) -> Int { s.utf8.reduce(0) { $0 &* 10 &+ Int($1 &- 0x30) } }

    static func checkTable(_ t: [[String]]) throws {
        if t.count > maxRows { throw BizError.range(errorCode: MigrateErrorCodes.tooManyRows) }
    }

    static func cell(_ row: [String], _ c: Int) -> String {
        c >= 1 && c <= row.count ? row[c - 1] : ""
    }

    static func width(_ t: [[String]]) -> Int { t.map { $0.count }.max() ?? 0 }

    static func needCol(_ c: Int) throws -> Int {
        if c < 1 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badColumnNumber) }
        if c > maxCols { throw BizError.range(errorCode: MigrateErrorCodes.columnTooLarge) }
        return c
    }

    // ---------------------------------------------------------------- 10 進数（整数 × 10^-scale）
    struct Dec {
        var v: Big
        var s: Int
    }

    static let yen = Unicode.Scalar(0xA5)!

    static func readNumber(_ text: String, _ mode: Int) throws -> Dec {
        var s0 = cps(Bz.fullwidthAsciiToHalf(text)).map { c -> Unicode.Scalar in
            switch c.value {
            case 0xFF0D, 0x2212: return "-"
            case 0xFFE5: return yen
            case 0xFF0C: return ","
            default: return c
            }
        }
        s0 = strip(s0)
        var s = s0[...]
        func st(_ x: ArraySlice<Unicode.Scalar>) -> ArraySlice<Unicode.Scalar> { strip(Array(x))[...] }
        let bad = BizError.parse("読み取れません", errorCode: MigrateErrorCodes.numberUnreadable)
        var neg = 0
        if s.count >= 2 && s.first == "(" && s.last == ")" {
            neg += 1
            s = st(s.dropFirst().dropLast())
        }
        if let f = s.first, f.value == 0x25B3 || f.value == 0x25B2 {
            neg += 1
            s = st(s.dropFirst())
        }
        if s.first == "+" || s.first == "-" {
            if s.first == "-" { neg += 1 }
            s = st(s.dropFirst())
        }
        if s.first == yen {
            s = st(s.dropFirst())
            if s.first == "+" || s.first == "-" {
                if s.first == "-" { neg += 1 }
                s = st(s.dropFirst())
            }
        }
        if s.last?.value == 0x5186 { s = st(s.dropLast()) }
        if s.last == "-" {
            neg += 1
            s = st(s.dropLast())
        }
        if neg > 1 || s.isEmpty { throw bad }
        var ip = Array(s)
        var fp: Cps = []
        if let i = s.firstIndex(of: ".") {
            ip = Array(s[s.startIndex..<i])
            fp = Array(s[(i + 1)...])
            if !fp.isAsciiDigits { throw bad }
        }
        if ip.contains(",") {
            let g = ip.splitBy(cps(","))
            var ok = (1...3).contains(g[0].count)
            if g[1...].contains(where: { $0.count != 3 }) { ok = false }
            if g.contains(where: { !$0.isAsciiDigits }) { ok = false }
            if !ok { throw bad }
            ip = g.flatMap { $0 }
        }
        if !ip.isAsciiDigits { throw bad }
        var k = 0
        while k < ip.count && ip[k] == "0" { k += 1 }
        ip = Array(ip[k...])
        if ip.isEmpty { ip = ["0"] }
        switch mode {
        case 2:
            while fp.last == "0" { fp.removeLast() }
        case 1:
            if fp.contains(where: { $0 != "0" }) { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.notWholeNumber) }
            fp = []
        default: break
        }
        let nd = ip == ["0"] ? 0 : ip.count
        if nd + fp.count > maxDigits { throw BizError.range(errorCode: MigrateErrorCodes.numberTooLong) }
        var v = Big.parseDigits((ip + fp).map { UInt8($0.value) }) ?? .zero
        if neg > 0 && !v.isZero { v = v.negated }
        return Dec(v: v, s: fp.count)
    }

    static func fmtDec(_ v: Big, _ scale: Int) -> String { Bz.formatDecimalBig(v, scale: scale) }

    static func rescale(_ v: Big, _ s: Int, _ n: Int, _ mode: Int) throws -> Big {
        if n >= s { return v * Big.pow10(n - s) }
        return try Bz.bigRoundDiv(v, Big.pow10(s - n), mode)
    }

    static func nDigits(_ v: Big) -> Int { v.abs.description.utf8.count }

    static func decCmp(_ a: Dec, _ b: Dec) -> Int {
        let s = max(a.s, b.s)
        let x = a.v * Big.pow10(s - a.s)
        let y = b.v * Big.pow10(s - b.s)
        return x < y ? -1 : (x == y ? 0 : 1)
    }

    static func sumScaled(_ vals: [Dec], _ check: Bool) throws -> (Big, Int) {
        let sc = vals.map { $0.s }.max() ?? 0
        if sc > maxScaleSum { throw BizError.range(errorCode: MigrateErrorCodes.scaleTooLarge) }
        var total = Big.zero
        for d in vals { total = total + d.v * Big.pow10(sc - d.s) }
        if check && total.abs > i63() { throw BizError.range(errorCode: MigrateErrorCodes.sumOutOfRange) }
        return (total, sc)
    }

    // ---------------------------------------------------------------- 空・真偽のゆれ
    private static let blankTokens: [Cps] = ["", "null", "nil", "n/a", "-", "--", "\\n"].map { cps($0) }
    private static let trueTokens: [Cps] = ["1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真"].map { cps($0) }
    private static let falseTokens: [Cps] = ["0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽"].map { cps($0) }

    private static func tok(_ s: String) -> Cps { asciiLower(strip(cps(Bz.fullwidthAsciiToHalf(s)))) }

    static func isBlank(_ text: String) -> Bool { blankTokens.contains(tok(text)) }

    static func parseBool(_ text: String) throws -> Bool? {
        let t = tok(text)
        if blankTokens.contains(t) { return nil }
        if trueTokens.contains(t) { return true }
        if falseTokens.contains(t) { return false }
        throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badBool)
    }

    // ---------------------------------------------------------------- 長さ・文字
    static func charLen(_ c: Unicode.Scalar, _ unit: Int) throws -> Int {
        if unit == 0 { return 1 }
        if unit == 2 {
            let u = c.value
            return u < 0x80 ? 1 : (u < 0x800 ? 2 : (u < 0x10000 ? 3 : 4))
        }
        if !Cp932.isCp932Char(Int(c.value)) { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.charNotCp932) }
        let u = c.value
        return (u <= 0x7F || (0xFF61...0xFF9F).contains(u)) ? 1 : 2
    }

    static func textLength(_ s: String, _ unit: Int) throws -> Int {
        var n = 0
        for c in s.unicodeScalars { n += try charLen(c, unit) }
        return n
    }

    static func runeLen(_ s: String) -> Int { s.unicodeScalars.count }
}
