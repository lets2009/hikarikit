// 日割り（dates.terms.prorate・prorate_business）。

public enum Prorate {
    private static func prorateArgs(_ amount: Int, _ a: Int, _ b: Int) throws -> (Int, Int, Int, Int) {
        if amount < 0 { throw BizError.invalid("金額が負です", errorCode: DatesTermsErrorCodes.negativeAmount) }
        if amount > TermsCore.amountMaxProrate { throw BizError.range("金額は 10^12 までです", errorCode: DatesTermsErrorCodes.amountTooLarge) }
        if a > b { throw BizError.invalid("開始が終了より後です", errorCode: DatesCalcErrorCodes.endBeforeStart) }
        let (ya, ma, da) = DatesCore.fromOrd(a)
        let (yb, mb, db) = DatesCore.fromOrd(b)
        if ya != yb || ma != mb { throw BizError.invalid("開始と終了は同じ月です", errorCode: DatesTermsErrorCodes.notSameMonth) }
        return (ya, ma, da, db)
    }

    public static func prorate(_ amount: Int, _ fromDate: CalendarDate, _ toDate: CalendarDate, _ basis: Int, _ mode: Int) throws -> Int { do {
        try TermsCore.needEnum(basis, [0, 1])
        try TermsCore.needEnum(mode, [0, 1, 2, 3])
        let a = try DatesCore.ordOf(fromDate)
        let b = try DatesCore.ordOf(toDate)
        let (y, m, da, db) = try prorateArgs(amount, a, b)
        let dm = DatesCore.dim(y, m)
        if da == 1 && db == dm { return amount }
        var days = b - a + 1
        if basis == 0 { return try Bz.roundDiv(amount * days, dm, mode) }
        if days > 30 { days = 30 }
        return try Bz.roundDiv(amount * days, 30, mode)
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_PRORATE, [amount, fromDate, toDate, basis, mode])
        }
    }

    public static func prorateBusiness(_ amount: Int, _ fromDate: CalendarDate, _ toDate: CalendarDate, _ calendar: String,
                                       _ mode: Int) throws -> Int { do {
        try TermsCore.needEnum(mode, [0, 1, 2, 3])
        let a = try DatesCore.ordOf(fromDate)
        let b = try DatesCore.ordOf(toDate)
        let (y, m, _, _) = try prorateArgs(amount, a, b)
        let cal = try TermsCore.parseCalendar(calendar)
        let first = DatesCore.toOrd(y, m, 1)
        let last = DatesCore.toOrd(y, m, DatesCore.dim(y, m))
        var den = 0
        for n in first...last where try CompanyCalendar.isBd(cal, n) { den += 1 }
        if den == 0 { throw BizError.invalid("その月に営業日がありません", errorCode: DatesTermsErrorCodes.noBusinessDayInMonth) }
        var num = 0
        for n in a...b where try CompanyCalendar.isBd(cal, n) { num += 1 }
        return try Bz.roundDiv(amount * num, den, mode)
        } catch let lookError {
            throw lookAt(lookError, DatesTermsErrorCodes.LOOK_TERMS_PRORATE_BUSINESS, [amount, fromDate, toDate, calendar, mode])
        }
    }
}
