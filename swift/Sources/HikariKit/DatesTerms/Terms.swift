// 締め日・支払条件（dates.terms.*）。

/// 読み取った支払条件（内部用）。days が 0 以上なら「N 日後払い」
struct TermsSpec {
    var close: Int
    var after: Int
    var pay: Int
    var days: Int

    func spec() -> String {
        if days >= 0 { return "close=\(close);days=\(days)" }
        return "close=\(close);after=\(after);pay=\(pay)"
    }

    func japanese() -> String {
        let c = close != 0 ? "\(close)日" : "月末"
        if days >= 0 { return "\(c)締め\(days)日後払い" }
        let p = pay != 0 ? "\(pay)日" : "末"
        let a = after <= 2 ? ["当月", "翌月", "翌々月"][after] : "\(after)か月後の"
        return "\(c)締め\(a)\(p)払い"
    }
}

public enum Terms {
    private static func day31(_ v: Int) -> Int { v == 31 ? 0 : v }

    private static func specTerms(_ text: String) throws -> TermsSpec {
        let spec = try Bz.parseSpec(text, allowed: ["close", "after", "pay", "days"])
        let closeV = try Bz.specInt(spec, "close", lo: 0, hi: 31)
        if spec.has("days") {
            for k in ["after", "pay"] where spec.has(k) { throw BizError.invalid(at: k, errorCode: DatesTermsErrorCodes.specKeyNotAllowed) }
            return TermsSpec(close: day31(closeV), after: 0, pay: 0,
                             days: try Bz.specInt(spec, "days", lo: 1, hi: TermsCore.siteDaysMax))
        }
        let after = try Bz.specInt(spec, "after", lo: 0, hi: 120)
        let pay = try Bz.specInt(spec, "pay", lo: 0, hi: 31)
        return TermsSpec(close: day31(closeV), after: after, pay: day31(pay), days: -1)
    }

    private static let paySuffix: [Cps] = ["", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"].map { cps($0) }

    private static func inSuffix(_ s: ArraySlice<Unicode.Scalar>) -> Bool { paySuffix.contains(Array(s)) }

    private static func dayAt(_ s: Cps, _ i: Int) throws -> (Int, Int)? {
        for w in ["月末日", "月末", "末日", "末"] where TermsCore.hasAt(s, i, w) {
            return (0, i + cps(w).count)
        }
        if i < s.count && TermsCore.isDigit(s[i]) {
            let (n, j) = try TermsCore.digitsAt(s, i, 3)
            if j < s.count && s[j] == "日" {
                if n < 1 || n > 31 { throw BizError.invalid("日は 1〜31 です", errorCode: DatesTermsErrorCodes.badClosingDay) }
                return (day31(n), j + 1)
            }
        }
        return nil
    }

    private static func phrasePay(_ s: Cps, _ i: Int, _ close: Int, _ after: Int) throws -> TermsSpec {
        guard let (pay, j) = try dayAt(s, i) else { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        if !inSuffix(s[min(j, s.count)...]) { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        return TermsSpec(close: close, after: after, pay: pay, days: -1)
    }

    private static func phraseTerms(_ text: String) throws -> TermsSpec {
        var s = TermsCore.squash(text)
        // 〆 → 締め
        var t: Cps = []
        for c in s {
            if c == "〆" { t.append("締"); t.append("め") } else { t.append(c) }
        }
        s = t
        if TermsCore.hasAt(s, 0, "毎月") { s = Array(s[2...]) }
        guard let (closeV, i0) = try dayAt(s, 0) else { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        var i = i0
        if TermsCore.hasAt(s, i, "締め") {
            i += 2
        } else if TermsCore.hasAt(s, i, "締") {
            i += 1
        } else {
            throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable)
        }
        if i < s.count && TermsCore.isDigit(s[i]) {
            let (n, j0) = try TermsCore.digitsAt(s, i, 4)
            var j = j0
            if j < s.count && s[j] == "日" && (TermsCore.hasAt(s, j + 1, "後") || TermsCore.hasAt(s, j + 1, "サイト")) {
                if n < 1 || n > TermsCore.siteDaysMax { throw BizError.invalid("日数は 1〜3650 です", errorCode: DatesTermsErrorCodes.badTermLength) }
                if TermsCore.hasAt(s, j + 1, "後") { j += 2 } else { j += 4 }
                if !inSuffix(s[min(j, s.count)...]) { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
                return TermsSpec(close: closeV, after: 0, pay: 0, days: n)
            }
            if j < s.count && TermsCore.kaChars.contains(s[j]) && TermsCore.hasAt(s, j + 1, "月後") {
                if n < 1 || n > 120 { throw BizError.invalid("月数は 1〜120 です", errorCode: DatesTermsErrorCodes.badTermLength) }
                i = j + 3
                if TermsCore.hasAt(s, i, "の") { i += 1 }
                return try phrasePay(s, i, closeV, n)
            }
        }
        for (w, a) in [("翌々月", 2), ("翌翌月", 2), ("翌月", 1), ("当月", 0)] where TermsCore.hasAt(s, i, w) {
            return try phrasePay(s, i + cps(w).count, closeV, a)
        }
        throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable)
    }

    static func readTerms(_ text: String) throws -> TermsSpec {
        if text.unicodeScalars.contains("=") { return try specTerms(text) }
        return try phraseTerms(text)
    }

    private static func needClose(_ c: Int) throws {
        if c < 0 || c > 31 { throw BizError.invalid("締め日は 0〜31 です（0 と 31 は月末）", errorCode: DatesTermsErrorCodes.badClosingDay) }
    }

    private static func prevCloseNextDay(_ y: Int, _ m: Int, _ c: Int) throws -> Int {
        if y == 1 && m == 1 {
            if c == 0 || c >= 31 { return 1 }
            throw BizError.range("0001-01 より前の締め日は扱えません", errorCode: DatesErrorCodes.dateOutOfRange)
        }
        let (py, pm) = try DatesCore.ymAdd(y, m, -1)
        return TermsCore.closeOf(py, pm, c) + 1
    }

    /// 支払日（通日）
    static func payOrd(_ n: Int, _ t: TermsSpec) throws -> Int {
        let e = try TermsCore.closingOrd(n, t.close)
        if t.days >= 0 { return try DatesCore.chk(e + t.days) }
        let (y, m, _) = DatesCore.fromOrd(e)
        let (y2, m2) = try DatesCore.ymAdd(y, m, t.after)
        return TermsCore.closeOf(y2, m2, t.pay)
    }

    private static func needNaming(_ c: Int, _ naming: Int) throws {
        if naming == 1 && c > 28 { throw BizError.invalid("期間の始まりの月で名づけるのは締め日 0〜28 だけです", errorCode: DatesTermsErrorCodes.namingClosingDay) }
    }

    /// 支払条件の書き方（「末締め翌月末払い」や close=0;after=1;pay=0）を spec の書き方にそろえる
    public static func parse(_ text: String) throws -> String { do { return try readTerms(text).spec()
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_PARSE, [text])
        }
    }

    /// 支払条件を日本語の書き方にそろえる
    public static func format(_ text: String) throws -> String { do { return try readTerms(text).japanese()
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_FORMAT, [text])
        }
    }

    private static func closingArg(_ v: Int) throws -> Int {
        if v < 0 || v > 31 { throw BizError.invalid("締め日は 0〜31 です（0 と 31 は月末）", errorCode: DatesTermsErrorCodes.badClosingDay) }
        return v
    }

    public static func closingDate(_ date: CalendarDate, _ closingDay: Int) throws -> CalendarDate { do {
        let c = try closingArg(closingDay)
        return try DatesCore.dateOf(try TermsCore.closingOrd(try DatesCore.ordOf(date), c))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATE, [date, closingDay])
        }
    }

    public static func closingPeriod(_ date: CalendarDate, _ closingDay: Int) throws -> [CalendarDate] { do {
        let c = try closingArg(closingDay)
        let e = try TermsCore.closingOrd(try DatesCore.ordOf(date), c)
        let (y, m, _) = DatesCore.fromOrd(e)
        return [try DatesCore.dateOf(try prevCloseNextDay(y, m, c)), try DatesCore.dateOf(e)]
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_PERIOD, [date, closingDay])
        }
    }

    public static func closingDates(_ fromYm: String, _ toYm: String, _ closingDay: Int) throws -> [CalendarDate] { do {
        let (ya, ma) = try DatesCore.parseYm(fromYm)
        let (yb, mb) = try DatesCore.parseYm(toYm)
        try needClose(closingDay)
        let cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1
        if cnt > TermsCore.monthLimit { throw BizError.range("月の一覧は 1200 か月までです", errorCode: DatesTermsErrorCodes.tooManyMonths) }
        var out: [CalendarDate] = []
        var k = 0
        while k < cnt {
            let (y, m) = try DatesCore.ymAdd(ya, ma, k)
            out.append(try DatesCore.dateOf(TermsCore.closeOf(y, m, closingDay)))
            k += 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATES, [fromYm, toYm, closingDay])
        }
    }

    /// 日付が属する月度の名前（YYYY-MM）。naming 0 は期間の終わりの月・1 は始まりの月
    public static func fiscalMonth(_ date: CalendarDate, _ closingDay: Int, _ naming: Int) throws -> String { do {
        try TermsCore.needEnum(naming, [0, 1])
        try needClose(closingDay)
        try needNaming(closingDay, naming)
        var (y, m, _) = DatesCore.fromOrd(try TermsCore.closingOrd(try DatesCore.ordOf(date), closingDay))
        if naming == 1 && closingDay != 0 {
            (y, m) = try DatesCore.ymAdd(y, m, -1)
        }
        return DatesCore.fmtYm(y, m)
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH, [date, closingDay, naming])
        }
    }

    public static func fiscalMonthRange(_ ym: String, _ closingDay: Int, _ naming: Int) throws -> [CalendarDate] { do {
        try TermsCore.needEnum(naming, [0, 1])
        let (y, m) = try DatesCore.parseYm(ym)
        try needClose(closingDay)
        try needNaming(closingDay, naming)
        if naming == 1 && closingDay != 0 {
            let (y2, m2) = try DatesCore.ymAdd(y, m, 1)
            return [try DatesCore.dateOf(TermsCore.closeOf(y, m, closingDay) + 1),
                    try DatesCore.dateOf(TermsCore.closeOf(y2, m2, closingDay))]
        }
        return [try DatesCore.dateOf(try prevCloseNextDay(y, m, closingDay)),
                try DatesCore.dateOf(TermsCore.closeOf(y, m, closingDay))]
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH_RANGE, [ym, closingDay, naming])
        }
    }

    public static func paymentDate(_ date: CalendarDate, _ termsText: String, _ calendar: String, _ adjust: Int) throws -> CalendarDate { do {
        try TermsCore.needEnum(adjust, [0, 1, 2, 3, 4])
        let t = try readTerms(termsText)
        let cal = try TermsCore.parseCalendar(calendar)
        return try DatesCore.dateOf(try TermsCore.adjustDay(cal, try payOrd(try DatesCore.ordOf(date), t), adjust))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATE, [date, termsText, calendar, adjust])
        }
    }

    public static func paymentDates(_ fromYm: String, _ toYm: String, _ termsText: String, _ calendar: String,
                                    _ adjust: Int) throws -> [CalendarDate] { do {
        try TermsCore.needEnum(adjust, [0, 1, 2, 3, 4])
        let (ya, ma) = try DatesCore.parseYm(fromYm)
        let (yb, mb) = try DatesCore.parseYm(toYm)
        let t = try readTerms(termsText)
        let cal = try TermsCore.parseCalendar(calendar)
        let cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1
        if cnt > TermsCore.monthLimit { throw BizError.range("月の一覧は 1200 か月までです", errorCode: DatesTermsErrorCodes.tooManyMonths) }
        var out: [CalendarDate] = []
        var k = 0
        while k < cnt {
            let (y, m) = try DatesCore.ymAdd(ya, ma, k)
            let p = try payOrd(TermsCore.closeOf(y, m, t.close), t)
            out.append(try DatesCore.dateOf(try TermsCore.adjustDay(cal, p, adjust)))
            k += 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATES, [fromYm, toYm, termsText, calendar, adjust])
        }
    }

    public static func billDueDate(_ date: CalendarDate, _ site: String, _ calendar: String, _ adjust: Int) throws -> CalendarDate { do {
        try TermsCore.needEnum(adjust, [0, 1, 2, 3, 4])
        let s = TermsCore.squash(site)
        if s.isEmpty { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        let (v, j) = try TermsCore.digitsAt(s, 0, 6)
        let rest = Array(s[j...])
        let kind: Character
        if ["日", "d", "日間"].map({ cps($0) }).contains(rest) {
            kind = "d"
        } else if ["m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月"].map({ cps($0) }).contains(rest) {
            kind = "m"
        } else {
            throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable)
        }
        if v < 1 { throw BizError.invalid("サイトは 1 以上です", errorCode: DatesTermsErrorCodes.badTermLength) }
        let cal = try TermsCore.parseCalendar(calendar)
        let base = try DatesCore.ordOf(date)
        let d: Int
        if kind == "d" {
            if v > TermsCore.siteDaysMax { throw BizError.range("日数は 3650 までです", errorCode: DatesTermsErrorCodes.termTooLong) }
            d = try DatesCore.chk(base + v)
        } else {
            if v > TermsCore.siteMonthsMax { throw BizError.range("月数は 120 までです", errorCode: DatesTermsErrorCodes.termTooLong) }
            d = try DateCalc.addMonthsOrd(base, v, 0)
        }
        return try DatesCore.dateOf(try TermsCore.adjustDay(cal, d, adjust))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_BILL_DUE_DATE, [date, site, calendar, adjust])
        }
    }
}
