// 繰り返しの予定（dates.terms.recur_next）。

public enum Recur {
    private static let recCommon = ["type", "include", "adjust"]
    private static let wdNames = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
    private static let recScanLimit = 200_000
    /// 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか
    private static let recBack = 62
    /// カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）
    private static let recBdBudget = 300_000

    private static func recKeys(_ typ: String) -> [String]? {
        switch typ {
        case "daily": return ["interval"]
        case "weekly": return ["interval", "weekday"]
        case "monthly_day": return ["interval", "day", "short"]
        case "monthly_end": return ["interval"]
        case "monthly_nth": return ["interval", "nth", "weekday"]
        case "monthly_bd": return ["interval", "nth"]
        case "yearly": return ["interval", "month", "day", "short"]
        default: return nil
        }
    }

    private static func recIntervalMax(_ typ: String) -> Int {
        switch typ {
        case "daily": return 3700
        case "weekly": return 520
        case "yearly": return 100
        default: return 120
        }
    }

    private struct Rule {
        var typ = ""
        var interval = 1
        var include = 0
        var adjust = 0
        var short = ""
        var weekdays: [Int] = []
        var weekday = 0
        var day = 0
        var nth = 0
        var month = 0
    }

    private static func wdIndex(_ s: String) -> Int? { wdNames.firstIndex { same($0, s) } }

    private static func parseRule(_ text: String) throws -> Rule {
        var names = Set(recCommon)
        for t in ["daily", "weekly", "monthly_day", "monthly_end", "monthly_nth", "monthly_bd", "yearly"] {
            for k in recKeys(t) ?? [] { names.insert(k) }
        }
        let spec = try Bz.parseSpec(text, allowed: names.sorted())
        let typ = spec.get("type") ?? ""
        guard let keys = recKeys(typ), spec.has("type") else { throw BizError.invalid(at: "type", errorCode: DatesTermsErrorCodes.badRule) }
        for k in spec.names where !recCommon.contains(k) && !keys.contains(k) {
            throw BizError.invalid(at: k, errorCode: DatesTermsErrorCodes.specKeyNotAllowed)
        }
        var r = Rule()
        r.typ = typ
        r.interval = try Bz.specInt(spec, "interval", lo: 1, hi: recIntervalMax(typ), default: 1)
        r.include = try Bz.specInt(spec, "include", lo: 0, hi: 1, default: 0)
        r.adjust = try Bz.specInt(spec, "adjust", lo: 0, hi: 4, default: 0)
        if keys.contains("short") {
            let sh = spec.get("short") ?? "clip"
            if !same(sh, "clip") && !same(sh, "skip") { throw BizError.invalid(at: "short", errorCode: DatesTermsErrorCodes.badRule) }
            r.short = sh
        }
        switch typ {
        case "weekly":
            guard let w = spec.get("weekday") else { throw BizError.invalid(at: "weekday", errorCode: DatesTermsErrorCodes.badRule) }
            var seen = Set<Int>()
            for t in w.utf8.split(separator: 0x2C, omittingEmptySubsequences: false) {
                guard let i = wdIndex(String(decoding: t, as: UTF8.self)) else { throw BizError.invalid(at: "weekday", errorCode: DatesTermsErrorCodes.badRule) }
                seen.insert(i + 1)
            }
            r.weekdays = seen.sorted()
        case "monthly_day":
            r.day = try Bz.specInt(spec, "day", lo: 1, hi: 31)
        case "monthly_nth":
            let nth = try Bz.specInt(spec, "nth", lo: -5, hi: 5)
            if nth == 0 { throw BizError.invalid(at: "nth", errorCode: DatesTermsErrorCodes.badRule) }
            r.nth = nth
            guard let w = spec.get("weekday"), let i = wdIndex(w) else { throw BizError.invalid(at: "weekday", errorCode: DatesTermsErrorCodes.badRule) }
            r.weekday = i + 1
        case "monthly_bd":
            let nth = try Bz.specInt(spec, "nth", lo: -23, hi: 23)
            if nth == 0 { throw BizError.invalid(at: "nth", errorCode: DatesTermsErrorCodes.badRule) }
            r.nth = nth
        case "yearly":
            r.month = try Bz.specInt(spec, "month", lo: 1, hi: 12)
            r.day = try Bz.specInt(spec, "day", lo: 1, hi: 31)
            if r.day > DatesCore.dim(2000, r.month) { throw BizError.invalid(at: "day", errorCode: DatesTermsErrorCodes.badRule) }
        default: break
        }
        return r
    }

    private final class Budget {
        let cal: TermsCal
        var n = 0
        init(_ cal: TermsCal) { self.cal = cal }

        func bd(_ d: Int) throws -> Bool {
            n += 1
            if n > Recur.recBdBudget { throw BizError.range("カレンダーを調べる回数が多すぎます", errorCode: DatesTermsErrorCodes.searchTooWide) }
            return try CompanyCalendar.isBd(cal, d)
        }

        func step(_ d: Int, _ dir: Int) throws -> Int {
            var c = d
            for _ in 0..<DatesCore.listLimit {
                c += dir
                if c < DatesCore.minOrd || c > DatesCore.maxOrd { throw BizError.range("範囲の外です", errorCode: DatesErrorCodes.dateOutOfRange) }
                if try bd(c) { return c }
            }
            throw BizError.range("範囲の外です", errorCode: DatesCalendarErrorCodes.noBusinessDayInLimit)
        }

        func adjust(_ d: Int, _ mode: Int) throws -> Int {
            if mode == 0 { return d }
            if try bd(d) { return d }
            if mode == 1 { return try step(d, 1) }
            if mode == 2 { return try step(d, -1) }
            let (y, m, _) = DatesCore.fromOrd(d)
            func same(_ x: Int) -> Bool {
                let (a, c, _) = DatesCore.fromOrd(x)
                return a == y && c == m
            }
            if mode == 3 {
                let f = try step(d, 1)
                if same(f) { return f }
                return try step(d, -1)
            }
            let p = try step(d, -1)
            if same(p) { return p }
            return try step(d, 1)
        }

        func nthBd(_ y: Int, _ m: Int, _ k: Int) throws -> Int? {
            try DatesCore.needMonth(m)
            try DatesCore.needYear(y)
            let first = DatesCore.toOrd(y, m, 1)
            let dm = DatesCore.dim(y, m)
            let want = k < 0 ? -k : k
            var c = 0
            for i in 0..<dm {
                let d = k < 0 ? first + dm - 1 - i : first + i
                if try bd(d) {
                    c += 1
                    if c == want { return d }
                }
            }
            return nil
        }
    }

    private static func candidates(_ r: Rule, _ anchor: Int, _ lo: Int, _ b: Budget, _ f: (Int, Budget) throws -> Bool) throws {
        let typ = r.typ
        let itv = r.interval
        var scans = 0
        if typ == "daily" {
            var k = max(0, -Bz.floorDiv(anchor - lo, itv))
            while true {
                let c = anchor + k * itv
                if c > DatesCore.maxOrd { return }
                if !(try f(c, b)) { return }
                k += 1
            }
        }
        if typ == "weekly" {
            let w0 = anchor - (DatesCore.isoWd(anchor) - 1)
            let stp = 7 * itv
            var k = max(0, Bz.floorDiv(lo - w0, stp))
            while true {
                let base = w0 + k * stp
                if base > DatesCore.maxOrd { return }
                for wd in r.weekdays {
                    let c = base + wd - 1
                    if c >= anchor && c >= lo {
                        if c > DatesCore.maxOrd { return }
                        if !(try f(c, b)) { return }
                    }
                }
                k += 1
            }
        }
        let (ay, am, _) = DatesCore.fromOrd(anchor)
        if typ == "yearly" {
            let (ly, _, _) = DatesCore.fromOrd(lo)
            var k = max(0, Bz.floorDiv(ly - ay, itv))
            while true {
                let y = ay + k * itv
                if y > 9999 { return }
                scans += 1
                if scans > recScanLimit { throw BizError.range("探す範囲が広すぎます", errorCode: DatesTermsErrorCodes.searchTooWide) }
                let mo = r.month
                let d = r.day
                var c = -1
                if d <= DatesCore.dim(y, mo) {
                    c = DatesCore.toOrd(y, mo, d)
                } else if same(r.short, "clip") {
                    c = DatesCore.toOrd(y, mo, DatesCore.dim(y, mo))
                }
                if c >= 0 && c >= anchor && c >= lo {
                    if !(try f(c, b)) { return }
                }
                k += 1
            }
        }
        let idx0 = ay * 12 + am - 1
        let (ly, lm, _) = DatesCore.fromOrd(lo)
        var k = max(0, Bz.floorDiv(ly * 12 + lm - 1 - idx0, itv))
        while true {
            let y = Bz.floorDiv(idx0 + k * itv, 12)
            let m = Bz.floorMod(idx0 + k * itv, 12) + 1
            if y > 9999 { break }
            scans += 1
            if scans > recScanLimit { throw BizError.range("探す範囲が広すぎます", errorCode: DatesTermsErrorCodes.searchTooWide) }
            let dm = DatesCore.dim(y, m)
            var c = -1
            switch typ {
            case "monthly_day":
                if r.day <= dm {
                    c = DatesCore.toOrd(y, m, r.day)
                } else if same(r.short, "clip") {
                    c = DatesCore.toOrd(y, m, dm)
                }
            case "monthly_end":
                c = DatesCore.toOrd(y, m, dm)
            case "monthly_nth":
                let nth = r.nth
                let wd = r.weekday
                let day: Int
                if nth > 0 {
                    let first = DatesCore.toOrd(y, m, 1)
                    day = 1 + Bz.floorMod(wd - DatesCore.isoWd(first), 7) + (nth - 1) * 7
                } else {
                    let last = DatesCore.toOrd(y, m, dm)
                    day = dm - Bz.floorMod(DatesCore.isoWd(last) - wd, 7) - (-nth - 1) * 7
                }
                if day >= 1 && day <= dm { c = DatesCore.toOrd(y, m, day) }
            default:
                if let d = try b.nthBd(y, m, r.nth) { c = d }
            }
            if c >= 0 && c >= anchor && c >= lo {
                if !(try f(c, b)) { break }
            }
            k += 1
        }
    }

    public static func recurNext(_ ruleText: String, _ anchor: CalendarDate, _ from: CalendarDate, _ n: Int,
                                 _ calendar: String) throws -> [CalendarDate] { do {
        let rl = try parseRule(ruleText)
        if n < 1 { throw BizError.invalid("個数は 1 以上です", errorCode: DatesTermsErrorCodes.badCount) }
        if n > TermsCore.listLimit { throw BizError.range("個数は 3700 までです", errorCode: BizcoreErrorCodes.tooManyItems) }
        let b = Budget(try TermsCore.parseCalendar(calendar))
        let a = try DatesCore.ordOf(anchor)
        let fr = try DatesCore.ordOf(from)
        let inc = rl.include != 0 ? 0 : 1
        let lo = max(a, fr + inc)
        let rawLo = max(a, lo - recBack)
        var out: [CalendarDate] = []
        var last = 0
        var done = false
        let adjMode = rl.adjust
        try candidates(rl, a, rawLo, b) { c, bb in
            let adj = try bb.adjust(c, adjMode)
            if adj <= last { return true }
            last = adj
            if adj >= lo {
                out.append(try DatesCore.dateOf(adj))
                if out.count == n {
                    done = true
                    return false
                }
            }
            return true
        }
        if done { return out }
        throw BizError.range("予定が 9999-12-31 までに足りません", errorCode: DatesErrorCodes.dateOutOfRange)
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_RECUR_NEXT, [ruleText, anchor, from, n, calendar])
        }
    }
}
