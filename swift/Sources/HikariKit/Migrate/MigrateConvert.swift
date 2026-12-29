// 変換の定義（migrate.convert.*）。値の種類（kind）ごとの変換を、表の列の定義に従って表全体へ当てる。

public enum MigrateConvert {
    private typealias M = Mg

    private struct PSpec {
        var typ: String
        var lo = 0
        var hi = 0
        var defI = 0
        var defS = ""
        var hasDef: Bool
        var allowEmpty = true
        var cands: [String] = []
    }

    private static func pI(_ lo: Int, _ hi: Int, _ d: Int?) -> PSpec {
        PSpec(typ: "int", lo: lo, hi: hi, defI: d ?? 0, hasDef: d != nil)
    }

    private static func pS(_ d: String?) -> PSpec { PSpec(typ: "str", defS: d ?? "", hasDef: d != nil) }

    private static func pSn() -> PSpec {
        var p = pS(nil)
        p.allowEmpty = false
        return p
    }

    private static func pE(_ cands: [String], _ d: String) -> PSpec { PSpec(typ: "enum", defS: d, hasDef: true, cands: cands) }

    private struct Pv {
        var i: Int
        var s: String
    }

    private typealias KindFn = (String, [Pv]) throws -> String

    private struct KindDef {
        var spec: [PSpec]
        var blank: Bool
        var f: KindFn?
    }

    private static let kindNames = [
        "blank", "bool", "code_normalize", "concat", "const", "copy", "cp932_safe", "date", "date_format", "decimal", "default",
        "digits", "fit", "hankaku", "hira2kata", "int", "kanji", "kata2hira", "lower", "nayose_address", "nayose_company",
        "nayose_kana", "nayose_person", "nayose_text", "number", "pad", "phone", "postal", "replace", "scale", "split", "substr",
        "trim", "upper", "wareki", "wareki_format", "year_month", "zenkaku",
    ]

    private static let units = ["chars", "cp932", "utf8"]
    private static let fitModes = ["cut", "error"]

    private static func indexOf(_ xs: [String], _ s: String) -> Int { xs.firstIndex { same($0, s) } ?? -1 }

    private static func parseDateStr(_ t: String) throws -> CalendarDate {
        try M.libDate { try DateText.parseDate(M.strip(t)) }
    }

    private static func replaceAll(_ t: Cps, _ a: Cps, _ b: Cps) -> Cps {
        var out: Cps = []
        var i = 0
        while i < t.count {
            if let j = t.find(a, from: i) {
                out.append(contentsOf: t[i..<j])
                out.append(contentsOf: b)
                i = j + a.count
            } else {
                out.append(contentsOf: t[i...])
                break
            }
        }
        return out
    }

    private static let kindTable: [String: KindDef] = {
        var t: [String: KindDef] = [:]
        func k(_ n: String, _ spec: [PSpec], _ blank: Bool, _ f: KindFn?) { t[n] = KindDef(spec: spec, blank: blank, f: f) }
        k("copy", [], false) { s, _ in s }
        k("trim", [], false) { s, _ in M.strip(s) }
        k("const", [pS(nil)], false) { _, p in p[0].s }
        k("default", [pS(nil)], false) { s, p in M.isBlank(s) ? p[0].s : s }
        k("blank", [], false) { s, _ in M.isBlank(s) ? "" : s }
        k("upper", [], false) { s, _ in str(M.asciiUpper(cps(s))) }
        k("lower", [], false) { s, _ in str(M.asciiLower(cps(s))) }
        k("substr", [pI(1, M.maxLen, nil), pI(0, M.maxLen, nil)], false) { s, p in try MigrateValue.substrInner(s, p[0].i, p[1].i) }
        k("split", [pSn(), pI(1, M.maxLen, nil)], false) { s, p in try MigrateValue.splitPartInner(s, p[0].s, p[1].i) }
        k("pad", [pI(0, M.maxLen, nil), pS("0"), pE(["L", "R"], "L")], false) { s, p in
            try MigrateValue.padInner(s, p[0].i, p[1].s, same(p[2].s, "L") ? 0 : 1)
        }
        k("replace", [pSn(), pS(nil)], false) { s, p in str(replaceAll(cps(s), cps(p[0].s), cps(p[1].s))) }
        k("digits", [], false) { s, _ in
            str(cps(Bz.fullwidthAsciiToHalf(s)).filter { $0.value >= 0x30 && $0.value <= 0x39 })
        }
        k("fit", [pI(1, M.maxLen, nil), pE(units, "chars"), pE(fitModes, "cut")], false) { s, p in
            try MigrateValue.fitText(s, p[0].i, indexOf(units, p[1].s), indexOf(fitModes, p[2].s))
        }
        k("bool", [pS("true"), pS("false")], true) { s, p in try M.parseBool(s) == true ? p[0].s : p[1].s }
        k("number", [pI(0, 2, 0)], true) { s, p in
            if p[0].i < 0 || p[0].i > 2 { throw BizError.invalid("不正な値です") }
            let d = try M.readNumber(s, p[0].i)
            return M.fmtDec(d.v, d.s)
        }
        k("scale", [pI(0, 18, nil), pI(0, 3, 1)], true) { s, p in try MigrateValue.setScaleInner(s, p[0].i, p[1].i) }
        k("decimal", [pI(1, 38, nil), pI(0, 38, nil), pI(0, 3, 1)], true) { s, p in
            try MigrateValue.fitDecimal(s, p[0].i, p[1].i, p[2].i)
        }
        k("int", [pE(["8", "16", "32", "64"], "64"), pE(["0", "1"], "1")], true) { s, p in
            try MigrateValue.fitInt(s, M.atoi(p[0].s), same(p[1].s, "1"))
        }
        k("date", [], true) { s, _ in try parseDateStr(s).description }
        k("wareki", [], true) { s, _ in try M.libDate { try Wareki.parse(M.strip(s)) }.description }
        k("date_format", [pSn()], true) { s, p in try M.libDate { try DateText.formatDate(try parseDateStr(s), p[0].s) } }
        k("year_month", [], true) { s, _ in try M.libDate { try DateText.parseYearMonth(M.strip(s)) } }
        k("wareki_format", [pI(0, 3, 0)], true) { s, p in
            let d = try parseDateStr(s)
            let style: Wareki.Style
            switch p[0].i {
            case 0: style = .kanji
            case 1: style = .kanjiNum
            case 2: style = .alpha
            default: style = .alphaPad
            }
            return try M.libDate { try Wareki.format(d, style: style) }
        }
        k("hankaku", [pI(0, 15, 15)], false) { s, p in Kana.toHankaku(s, flags: p[0].i) }
        k("zenkaku", [pI(0, 15, 15)], false) { s, p in Kana.toZenkaku(s, flags: p[0].i) }
        k("hira2kata", [], false) { s, _ in Kana.hiraganaToKatakana(s) }
        k("kata2hira", [], false) { s, _ in Kana.katakanaToHiragana(s) }
        k("nayose_text", [pI(0, 255, 63)], false) { s, p in try M.lib { try Nayose.normalizeText(s, flags: p[0].i) } }
        k("nayose_company", [pI(0, 255, 63), pI(0, 2, 0)], false) { s, p in
            try M.lib { try Nayose.normalizeCompany(s, flags: p[0].i, corpMode: p[1].i) }
        }
        k("nayose_person", [pI(0, 255, 63)], false) { s, p in try M.lib { try Nayose.normalizePerson(s, flags: p[0].i) } }
        k("nayose_kana", [pI(0, 255, 63)], false) { s, p in try M.lib { try Nayose.normalizeKana(s, flags: p[0].i) } }
        k("nayose_address", [pI(0, 255, 63)], false) { s, p in try M.lib { try Nayose.normalizeAddress(s, flags: p[0].i) } }
        k("kanji", [], false) { s, _ in Nayose.standardKanji(s) }
        k("phone", [], true) { s, _ in try M.lib { try PhoneNumbers.formatPhone(M.strip(s)) } }
        k("postal", [], true) { s, _ in try M.lib { try PhoneNumbers.formatPostalCode(M.strip(s)) } }
        k("cp932_safe", [], false) { s, _ in Cp932.toCp932Safe(s) }
        k("code_normalize", [], false) { s, _ in CheckDigits.normalize(s) }
        k("concat", [pS("")], false, nil)
        return t
    }()

    private static func kindDef(_ kind: String) -> KindDef? { kindTable[kind] }

    private static func normParams(_ kind: String, _ params: [String]) throws -> [Pv] {
        guard let kd = kindDef(kind) else { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
        if params.count > kd.spec.count { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
        var out: [Pv] = []
        for (i, sp) in kd.spec.enumerated() {
            if i < params.count {
                let p = params[i]
                switch sp.typ {
                case "int":
                    if !M.isDig(p) || p.utf8.count > 9 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
                    let n = M.atoi(p)
                    if n < sp.lo || n > sp.hi { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
                    out.append(Pv(i: n, s: ""))
                case "enum":
                    if !sp.cands.contains(where: { same($0, p) }) { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
                    out.append(Pv(i: 0, s: p))
                default:
                    if p.isEmpty && !sp.allowEmpty { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
                    out.append(Pv(i: 0, s: p))
                }
            } else {
                if !sp.hasDef { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
                out.append(sp.typ == "int" ? Pv(i: sp.defI, s: "") : Pv(i: 0, s: sp.defS))
            }
        }
        if same(kind, "decimal") && out[1].i > out[0].i { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
        return out
    }

    private static func convertValue(_ text: String, _ kind: String, _ params: [String]) throws -> String {
        let p = try normParams(kind, params)
        guard let kd = kindDef(kind), let f = kd.f else { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.concatNeedsTable) }
        if kd.blank && M.isBlank(text) { return "" }
        return try f(text, p)
    }

    private struct Rule {
        var name: String
        var srcs: [Int]
        var kind: String
        var params: [Pv]
    }

    private static func prepDefs(_ defs: [[String]], _ ncols: Int) throws -> [Rule] {
        if defs.count > M.maxCols { throw BizError.range(errorCode: MigrateErrorCodes.tooManyRules) }
        if defs.isEmpty { throw BizError.invalid(at: "defs:0", "", errorCode: MigrateErrorCodes.emptyDefs) }
        var rules: [Rule] = []
        for (idx, r) in defs.enumerated() {
            func bad(_ c: String? = MigrateErrorCodes.badDefRow) -> BizError { BizError.invalid(at: "defs:\(idx + 1)", "", errorCode: c) }
            if r.count < 3 { throw bad() }
            let name = r[0], src = r[1], kind = r[2]
            if kindDef(kind) == nil { throw bad() }
            var srcs: [Int] = []
            if same(src, "0") {
                if !same(kind, "const") { throw bad() }
            } else {
                let parts = cps(src).splitBy(cps("+"))
                if parts.count > 1 && !same(kind, "concat") { throw bad() }
                for p in parts {
                    if !p.isAsciiDigits || p.count > 4 || p[0] == "0" || p.atoi > M.maxCols { throw bad(MigrateErrorCodes.badDefSource) }
                    if ncols > 0 && p.atoi > ncols { throw bad(MigrateErrorCodes.badDefSource) }
                    srcs.append(p.atoi)
                }
                if parts.count > M.maxLen { throw bad(MigrateErrorCodes.badDefSource) }
            }
            if same(kind, "const") && !same(src, "0") && srcs.count != 1 { throw bad() }
            let params: [Pv]
            do { params = try normParams(kind, Array(r[3...])) } catch { throw bad(M.errorCodeOf(error)) }
            rules.append(Rule(name: name, srcs: srcs, kind: kind, params: params))
        }
        return rules
    }

    private static func applyRule(_ row: [String], _ r: Rule) throws -> String {
        if same(r.kind, "concat") {
            let parts = r.srcs.map { M.cell(row, $0) }
            var out: Cps = []
            for (i, p) in parts.enumerated() {
                if i > 0 { out.append(contentsOf: cps(r.params[0].s)) }
                out.append(contentsOf: cps(p))
            }
            return str(out)
        }
        let t = r.srcs.isEmpty ? "" : M.cell(row, r.srcs[0])
        guard let kd = kindDef(r.kind) else { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badParam) }
        if kd.blank && M.isBlank(t) { return "" }
        guard let f = kd.f else { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.concatNeedsTable) }
        return try f(t, r.params)
    }

    private static func convertTable(_ table: [[String]], _ rules: [Rule], _ header: Bool, _ onError: Int,
                                     collect: Bool) throws -> ([[String]], [[String]]) {
        try M.checkTable(table)
        var out: [[String]] = []
        var errs: [[String]] = []
        if header && !table.isEmpty { out.append(rules.map { $0.name }) }
        for (idx, row) in table.enumerated() {
            let ri = idx + 1
            if header && ri == 1 { continue }
            var nw: [String] = []
            for (ki, r) in rules.enumerated() {
                let k = ki + 1
                do {
                    nw.append(try applyRule(row, r))
                } catch {
                    if collect {
                        let src = r.srcs.isEmpty ? "" : M.cell(row, r.srcs[0])
                        errs.append([String(ri), String(k), r.name, M.codeOf(error), src])
                    }
                    if !collect && onError == 0 { throw M.at(error, "\(ri):\(k)") }
                    if onError == 2 && !r.srcs.isEmpty { nw.append(M.cell(row, r.srcs[0])) } else { nw.append("") }
                }
            }
            out.append(nw)
        }
        return (out, errs)
    }

    private static func convOpts(_ options: String) throws -> (Bool, Int) {
        let o = try M.parseOpts(options, ["header", "on_error"])
        return (try M.optInt(o, "header", 0, 1, 0) == 1, try M.optInt(o, "on_error", 0, 2, 0))
    }

    private struct Limit {
        var col: Int
        var kind: String
        var a: [Int]
    }

    private static func limitArity(_ kind: String) -> Int? {
        if same(kind, "chars") || same(kind, "cp932") || same(kind, "utf8") { return 1 }
        if same(kind, "decimal") || same(kind, "int") { return 2 }
        return nil
    }

    private static func prepLimits(_ limits: [[String]]) throws -> [Limit] {
        if limits.count > M.maxCols { throw BizError.range(errorCode: MigrateErrorCodes.tooManyRules) }
        var out: [Limit] = []
        for (idx, r) in limits.enumerated() {
            let bad = BizError.invalid(at: "limits:\(idx + 1)", "", errorCode: MigrateErrorCodes.badLimitRow)
            if r.count < 3 || !M.isDig(r[0]) || r[0].utf8.count > 4 || r[0].utf8.first == 0x30 || M.atoi(r[0]) > M.maxCols { throw bad }
            let k = r[1]
            guard let n = limitArity(k) else { throw bad }
            if r.count != 2 + n { throw bad }
            if r[2...].contains(where: { !M.isDig($0) || $0.utf8.count > 9 }) { throw bad }
            let a = r[2...].map { M.atoi($0) }
            if n == 1 {
                if a[0] < 1 || a[0] > M.maxLen { throw bad }
            } else if same(k, "decimal") {
                if !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0]) { throw bad }
            } else {
                if !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1)) { throw bad }
            }
            out.append(Limit(col: M.atoi(r[0]), kind: k, a: a))
        }
        return out
    }

    public static func value(_ text: String, _ kind: String, _ params: [String]) throws -> String { do {
        return try convertValue(text, kind, params)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_VALUE, [text, kind, params])
        }
    }

    public static func kinds() throws -> [String] { kindNames.sorted { before($0, $1) } }

    public static func apply(_ table: [[String]], _ defs: [[String]], _ options: String) throws -> [[String]] { do {
        let (header, onError) = try convOpts(options)
        let rules = try prepDefs(defs, M.width(table))
        return try convertTable(table, rules, header, onError, collect: false).0
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_APPLY, [table, defs, options])
        }
    }

    public static func checkDefs(_ defs: [[String]], _ ncols: Int) throws -> Int { do {
        if ncols < 0 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        return try prepDefs(defs, ncols).count
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_CHECK_DEFS, [defs, ncols])
        }
    }

    public static func errors(_ table: [[String]], _ defs: [[String]], _ options: String) throws -> [[String]] { do {
        let (header, _) = try convOpts(options)
        let rules = try prepDefs(defs, M.width(table))
        return try convertTable(table, rules, header, 1, collect: true).1
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_ERRORS, [table, defs, options])
        }
    }

    public static func applyColumn(_ table: [[String]], _ col: Int, _ kind: String, _ params: [String], _ options: String) throws -> [[String]] { do {
        let (header, onError) = try convOpts(options)
        _ = try M.needCol(col)
        _ = try normParams(kind, params)
        if kindDef(kind)?.f == nil { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.concatNeedsTable) }
        try M.checkTable(table)
        var out: [[String]] = []
        for (idx, src) in table.enumerated() {
            let ri = idx + 1
            var row = src
            if !(header && ri == 1) {
                let t = M.cell(row, col)
                let v: String
                do {
                    v = try convertValue(t, kind, params)
                } catch {
                    if onError == 0 { throw M.at(error, "\(ri):\(col)") }
                    v = onError == 2 ? t : ""
                }
                while row.count < col { row.append("") }
                row[col - 1] = v
            }
            out.append(row)
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_APPLY_COLUMN, [table, col, kind, params, options])
        }
    }

    public static func findOverflow(_ table: [[String]], _ limits: [[String]], _ options: String) throws -> [[String]] { do {
        let o = try M.parseOpts(options, ["header"])
        let header = try M.optInt(o, "header", 0, 1, 0) == 1
        let lim = try prepLimits(limits)
        try M.checkTable(table)
        var out: [[String]] = []
        for (idx, row) in table.enumerated() {
            let ri = idx + 1
            if header && ri == 1 { continue }
            for l in lim {
                let t = M.cell(row, l.col)
                let k = l.kind
                let isNum = same(k, "decimal") || same(k, "int")
                if M.isBlank(t) && isNum { continue }
                if t.isEmpty && !isNum { continue }
                let rs = String(ri), cs = String(l.col)
                if !isNum {
                    let unit = indexOf(units, k)
                    do {
                        let n = try M.textLength(t, unit)
                        if n > l.a[0] { out.append([rs, cs, k, String(n), String(l.a[0])]) }
                    } catch {
                        out.append([rs, cs, k, "-", String(l.a[0])])
                    }
                } else if same(k, "decimal") {
                    if (try? MigrateValue.fitDecimal(t, l.a[0], l.a[1], 0)) == nil {
                        out.append([rs, cs, k, t, "\(l.a[0]),\(l.a[1])"])
                    }
                } else {
                    if (try? MigrateValue.fitInt(t, l.a[0], l.a[1] == 1)) == nil {
                        out.append([rs, cs, k, t, (l.a[1] == 1 ? "s" : "u") + String(l.a[0])])
                    }
                }
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_CONVERT_FIND_OVERFLOW, [table, limits, options])
        }
    }
}
