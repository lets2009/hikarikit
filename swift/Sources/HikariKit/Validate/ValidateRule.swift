// 1 つの値の検査の規則（validate.rule.*）。

struct RParam {
    var i = 0
    var s = ""
    var d = Mg.Dec(v: .zero, s: 0)
}

enum RTyp { case int, dec, date, mask, str }

struct RSpec {
    var typ: RTyp
    var lo = 0
    var hi = 0
    var def: Int? = nil
}

typealias RuleFn = (String, [RParam]) throws -> Bool

struct RuleDef {
    var spec: [RSpec]
    var list = false
    var code: Int
    var f: RuleFn?
}

public enum ValidateRule {
    private typealias M = Mg
    private typealias V = ValidateValue

    private static func ri(_ lo: Int, _ hi: Int, _ def: Int?) -> RSpec { RSpec(typ: .int, lo: lo, hi: hi, def: def) }
    private static func rt(_ t: RTyp) -> RSpec { RSpec(typ: t) }

    private static func lenOf(_ v: String, _ unit: Int) -> Int? { try? M.textLength(v, unit) }

    private static func dateIso(_ v: String) -> String? { (try? DateText.parseDate(M.strip(v)))?.description }

    private static func boolOk(_ v: String) -> Bool { ((try? M.parseBool(v)) ?? nil) != nil }

    private static func numCmp(_ v: String, _ bound: Mg.Dec) -> Int? { (try? M.readNumber(v, 0)).map { M.decCmp($0, bound) } }

    static let ruleTable: [String: RuleDef] = {
        var t: [String: RuleDef] = [:]
        func d(_ n: String, _ spec: [RSpec], _ code: Int, _ f: RuleFn?) { t[n] = RuleDef(spec: spec, code: code, f: f) }
        d("required", [], 101, nil)
        d("int", [], 111) { v, _ in V.isIntegerInner(v) }
        d("decimal", [ri(1, 38, nil), ri(0, 38, nil)], 112) { v, p in try V.isDecimalInner(v, p[0].i, p[1].i) }
        d("date", [ri(0, 2, 0)], 113) { v, p in try V.isDateInner(v, p[0].i) }
        d("time", [ri(0, 2, 0)], 114) { v, p in try V.isTimeInner(v, p[0].i) }
        d("yearmonth", [], 115) { v, _ in V.isYearMonthInner(v) }
        d("bool", [], 116) { v, _ in boolOk(v) }
        d("postal", [ri(0, 1, 0)], 117) { v, p in try V.isPostalInner(v, p[0].i) }
        d("phone", [], 118) { v, _ in PhoneNumbers.isValidPhone(v) }
        d("email", [ri(0, 1, 0)], 119) { v, p in try V.isEmailInner(v, p[0].i) }
        d("charset", [ri(1, 2047, nil)], 120) { v, p in try V.isCharsetInner(v, p[0].i) }
        d("cp932", [], 121) { v, _ in lenOf(v, 1) != nil }
        d("mynumber", [], 131) { v, _ in CheckDigits.isValidMyNumber(v) }
        d("corpno", [], 132) { v, _ in CheckDigits.isValidCorporateNumber(v) }
        d("invoice", [], 133) { v, _ in CheckDigits.isValidInvoiceNumber(v) }
        d("gtin", [], 134) { v, _ in CheckDigits.isValidGtin(v) }
        d("luhn", [], 135) { v, _ in CheckDigits.isValidLuhn(v) }
        d("maxlen", [ri(0, M.maxLen, nil), ri(0, 2, 0)], 141) { v, p in (lenOf(v, p[1].i).map { $0 <= p[0].i }) ?? false }
        d("minlen", [ri(0, M.maxLen, nil), ri(0, 2, 0)], 142) { v, p in (lenOf(v, p[1].i).map { $0 >= p[0].i }) ?? false }
        d("len", [ri(0, M.maxLen, nil), ri(0, 2, 0)], 143) { v, p in (lenOf(v, p[1].i).map { $0 == p[0].i }) ?? false }
        d("min", [rt(.dec)], 151) { v, p in (numCmp(v, p[0].d).map { $0 == 0 || $0 == 1 }) ?? false }
        d("max", [rt(.dec)], 152) { v, p in (numCmp(v, p[0].d).map { $0 == -1 || $0 == 0 }) ?? false }
        d("datemin", [rt(.date)], 153) { v, p in (dateIso(v).map { !keyLess(key($0), key(p[0].s)) }) ?? false }
        d("datemax", [rt(.date)], 154) { v, p in (dateIso(v).map { !keyLess(key(p[0].s), key($0)) }) ?? false }
        d("mask", [rt(.mask)], 161) { v, p in try V.matchesMaskInner(v, p[0].s) }
        d("prefix", [rt(.str)], 162) { v, p in v.utf8.starts(with: p[0].s.utf8) }
        d("suffix", [rt(.str)], 163) { v, p in Array(v.utf8).reversed().starts(with: Array(p[0].s.utf8).reversed()) }
        t["in"] = RuleDef(spec: [], list: true, code: 171) { v, p in p.contains { same($0.s, v) } }
        t["notin"] = RuleDef(spec: [], list: true, code: 172) { v, p in !p.contains { same($0.s, v) } }
        return t
    }()

    static func ruleDef(_ kind: String) -> RuleDef? { ruleTable[kind] }

    static func normRuleParams(_ kind: String, _ params: [String]) throws -> [RParam] {
        guard let rd = ruleDef(kind) else { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.unknownRule) }
        if rd.list {
            if params.isEmpty { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
            return params.map { RParam(s: $0) }
        }
        if params.count > rd.spec.count { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
        var out: [RParam] = []
        for (i, sp) in rd.spec.enumerated() {
            if i >= params.count {
                if sp.typ == .int, let d = sp.def {
                    out.append(RParam(i: d))
                    continue
                }
                throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam)
            }
            let p = params[i]
            switch sp.typ {
            case .dec: out.append(RParam(d: try M.readNumber(p, 0)))
            case .date:
                if V.dateParts(p, "-") == nil { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
                out.append(RParam(s: p))
            case .mask:
                _ = try V.maskParse(p)
                if p.isEmpty { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badMask) }
                out.append(RParam(s: p))
            case .int:
                if !M.isDig(p) || p.utf8.count > 9 || M.atoi(p) < sp.lo || M.atoi(p) > sp.hi { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
                out.append(RParam(i: M.atoi(p)))
            case .str:
                if p.isEmpty { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
                out.append(RParam(s: p))
            }
        }
        if same(kind, "decimal") && out[1].i > out[0].i { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badRuleParam) }
        return out
    }

    struct RuleP {
        var kind: String
        var p: [RParam]
    }

    /// 列の番号ごとの規則（番号の昇順）
    static func prepRules(_ rs: [[String]]) throws -> [(Int, [RuleP])] {
        if rs.count > 10000 { throw BizError.range(errorCode: ValidateErrorCodes.tooManyRules) }
        var cols: [Int: [RuleP]] = [:]
        for (idx, r) in rs.enumerated() {
            let bad = BizError.invalid(at: "rules:\(idx + 1)", "", errorCode: ValidateErrorCodes.badRuleRow)
            if r.count < 2 || !M.isDig(r[0]) || r[0].utf8.count > 4 || r[0].utf8.first == 0x30 || M.atoi(r[0]) > M.maxCols { throw bad }
            let p: [RParam]
            do { p = try normRuleParams(r[1], Array(r[2...])) } catch {
                // INVALID の誤りは番号を引き継ぐ。RANGE・PARSE は種類が変わるので、この行の番号にする
                let inv = (error as? BizError)?.kind == .invalid || (error as? HikariKitDateError)?.kind == .invalid
                throw BizError.invalid(at: "rules:\(idx + 1)", "", errorCode: inv ? M.errorCodeOf(error) : ValidateErrorCodes.badRuleRow)
            }
            cols[M.atoi(r[0]), default: []].append(RuleP(kind: r[1], p: p))
        }
        return cols.keys.sorted().map { ($0, cols[$0]!) }
    }

    public static func reasons() throws -> [[String]] {
        ValidateCore.reasonCodes.map { [String($0), ValidateCore.reason($0)] }
    }

    public static func checkValue(_ text: String, _ kind: String, _ params: [String]) throws -> Int { do {
        let p = try normRuleParams(kind, params)
        if same(kind, "required") { return M.strip(text).isEmpty ? 101 : 0 }
        if M.strip(text).isEmpty { return 0 }
        guard let rd = ruleDef(kind) else { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.unknownRule) }
        let ok = (try? rd.f?(text, p)) ?? false
        return ok ? 0 : rd.code
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_RULE_CHECK_VALUE, [text, kind, params])
        }
    }

    public static func checkRules(_ rs: [[String]]) throws -> Int { do {
        _ = try prepRules(rs)
        return rs.count
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_RULE_CHECK_RULES, [rs])
        }
    }
}
