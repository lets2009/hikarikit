// 契約の期間（dates.terms.contract_end ほか）。

public enum Contract {
    /// 期間の書き方（1年・6か月・2年6か月・90日・4週間など）→ ('m' 月数 か 'd' 日数)
    static func parsePeriod(_ text: String) throws -> (Character, Int) {
        let s = TermsCore.squash(text)
        if s.isEmpty { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        let bad = BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable)
        var i = 0
        var months = -1, days = -1
        var lastM = -1, lastD = -1
        while i < s.count {
            if !TermsCore.isDigit(s[i]) { throw bad }
            let (v, j0) = try TermsCore.digitsAt(s, i, 7)
            var j = j0
            if j >= s.count { throw bad }
            let grp: Character
            let rank: Int
            let mult: Int
            if s[j] == "年" || s[j] == "y" {
                (grp, rank, mult) = ("m", 0, 12)
                j += 1
            } else if TermsCore.kaChars.contains(s[j]) && TermsCore.hasAt(s, j + 1, "月") {
                (grp, rank, mult) = ("m", 1, 1)
                j += 2
            } else if s[j] == "月" || s[j] == "m" {
                (grp, rank, mult) = ("m", 1, 1)
                j += 1
            } else if TermsCore.hasAt(s, j, "週間") {
                (grp, rank, mult) = ("d", 0, 7)
                j += 2
            } else if s[j] == "週" || s[j] == "w" {
                (grp, rank, mult) = ("d", 0, 7)
                j += 1
            } else if s[j] == "日" || s[j] == "d" {
                (grp, rank, mult) = ("d", 1, 1)
                j += 1
            } else {
                throw bad
            }
            if grp == "m" {
                if rank <= lastM { throw bad }
                lastM = rank
            } else {
                if rank <= lastD { throw bad }
                lastD = rank
            }
            if j < s.count && s[j] == "間" && !(rank == 0 && grp == "d") { j += 1 }
            if grp == "m" {
                if months < 0 { months = 0 }
                months += v * mult
            } else {
                if days < 0 { days = 0 }
                days += v * mult
            }
            i = j
        }
        if months >= 0 && days >= 0 { throw bad }
        if months >= 0 {
            if months == 0 { throw BizError.invalid("期間が 0 です", errorCode: DatesTermsErrorCodes.badTermLength) }
            if months > TermsCore.termMonthsMax { throw BizError.range("期間が長すぎます", errorCode: DatesTermsErrorCodes.termTooLong) }
            return ("m", months)
        }
        if days == 0 { throw BizError.invalid("期間が 0 です", errorCode: DatesTermsErrorCodes.badTermLength) }
        if days > TermsCore.termDaysMax { throw BizError.range("期間が長すぎます", errorCode: DatesTermsErrorCodes.termTooLong) }
        return ("d", days)
    }

    /// 起算日 base（含む）から数えた期間の末日（通日）。月の期間は応当日の前日（応当日が無ければ月末）
    static func periodEnd(_ base: Int, _ kind: Character, _ n: Int) throws -> Int {
        if kind == "d" { return try DatesCore.chk(base + n - 1) }
        let (y, m, d) = DatesCore.fromOrd(base)
        let (y2, m2) = try DatesCore.ymAdd(y, m, n)
        if d <= DatesCore.dim(y2, m2) { return DatesCore.toOrd(y2, m2, d) - 1 }
        return DatesCore.toOrd(y2, m2, DatesCore.dim(y2, m2))
    }

    private static func firstBase(_ start: Int, _ firstDay: Int) throws -> Int {
        firstDay == 0 ? start : try DatesCore.chk(start + 1)
    }

    public static func contractEnd(_ start: CalendarDate, _ term: String, _ firstDay: Int) throws -> CalendarDate { do {
        try TermsCore.needEnum(firstDay, [0, 1])
        let (kind, n) = try parsePeriod(term)
        return try DatesCore.dateOf(try periodEnd(try firstBase(try DatesCore.ordOf(start), firstDay), kind, n))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_CONTRACT_END, [start, term, firstDay])
        }
    }

    public static func warrantyEnd(_ delivery: CalendarDate, _ term: String) throws -> CalendarDate { do {
        let (kind, n) = try parsePeriod(term)
        return try DatesCore.dateOf(try periodEnd(try DatesCore.chk(try DatesCore.ordOf(delivery) + 1), kind, n))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_WARRANTY_END, [delivery, term])
        }
    }

    public static func renewalEnd(_ start: CalendarDate, _ term: String, _ n: Int, _ firstDay: Int) throws -> CalendarDate { do {
        try TermsCore.needEnum(firstDay, [0, 1])
        let (kind, k) = try parsePeriod(term)
        if n < 0 { throw BizError.invalid("更新の回数が負です", errorCode: DatesTermsErrorCodes.badCount) }
        if n > TermsCore.renewLimit { throw BizError.range("更新の回数は 10000 までです", errorCode: DatesTermsErrorCodes.tooManyRenewals) }
        var e = try periodEnd(try firstBase(try DatesCore.ordOf(start), firstDay), kind, k)
        for _ in 0..<n { e = try periodEnd(try DatesCore.chk(e + 1), kind, k) }
        return try DatesCore.dateOf(e)
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_RENEWAL_END, [start, term, n, firstDay])
        }
    }

    public static func currentTerm(_ start: CalendarDate, _ term: String, _ on: CalendarDate, _ firstDay: Int) throws -> [CalendarDate] { do {
        try TermsCore.needEnum(firstDay, [0, 1])
        let (kind, k) = try parsePeriod(term)
        let s = try DatesCore.ordOf(start)
        let o = try DatesCore.ordOf(on)
        let base = try firstBase(s, firstDay)
        if o < s { throw BizError.invalid("調べる日が開始日より前です", errorCode: DatesTermsErrorCodes.onBeforeStart) }
        var frm = s
        var e = try periodEnd(base, kind, k)
        var cnt = 0
        while e < o {
            frm = try DatesCore.chk(e + 1)
            e = try periodEnd(frm, kind, k)
            cnt += 1
            if cnt > TermsCore.renewLimit { throw BizError.range("更新の回数が 10000 を超えます", errorCode: DatesTermsErrorCodes.tooManyRenewals) }
        }
        return [try DatesCore.dateOf(frm), try DatesCore.dateOf(e)]
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_CURRENT_TERM, [start, term, on, firstDay])
        }
    }

    public static func noticeDeadline(_ base: CalendarDate, _ notice: String, _ endMode: Int, _ calendar: String,
                                      _ adjust: Int) throws -> CalendarDate { do {
        try TermsCore.needEnum(endMode, [0, 1, 2])
        try TermsCore.needEnum(adjust, [0, 1, 2, 3, 4])
        let (kind, n) = try parsePeriod(notice)
        let cal = try TermsCore.parseCalendar(calendar)
        let b = try DatesCore.ordOf(base)
        let d = kind == "d" ? try DatesCore.chk(b - n) : try DateCalc.addMonthsOrd(b, -n, endMode)
        return try DatesCore.dateOf(try TermsCore.adjustDay(cal, d, adjust))
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_NOTICE_DEADLINE, [base, notice, endMode, calendar, adjust])
        }
    }
}
