/// 営業日のカレンダー。変更できない値型（スレッド安全）。
///
///     let cal = BusinessCalendar.standard                         // 土日祝休み
///     let company = BusinessCalendar.government                    // ＋年末年始
///         .withClosedDays([CalendarDate.of(2026, 8, 13)])          // ＋会社の休み
///     let d = try cal.addBusinessDays(CalendarDate.of(2026, 12, 25), 3)
public struct BusinessCalendar {

    /// 土曜
    public static let offSat = 0x01
    /// 日曜
    public static let offSun = 0x02
    /// 祝日・休日
    public static let offHoliday = 0x04
    /// 12/29〜1/3（官公庁・多くの会社）
    public static let offYearEnd = 0x08
    /// 12/31〜1/3（銀行）
    public static let offBank = 0x10

    /// 土日祝休み
    public static let standard = BusinessCalendar(flags: offSat | offSun | offHoliday)
    /// 土日祝と 12/29〜1/3 が休み
    public static let government = BusinessCalendar(flags: offSat | offSun | offHoliday | offYearEnd)
    /// 土日祝と 12/31〜1/3 が休み（銀行）
    public static let bank = BusinessCalendar(flags: offSat | offSun | offHoliday | offBank)

    /// 休みが続きすぎる設定で止まらないための上限
    private static let maxConsecutiveOff = 366

    /// OFF_* の組み合わせ
    public let flags: Int
    private let closedDays: Set<CalendarDate>

    /// OFF_* の組み合わせから作る
    public init(flags: Int) {
        self.flags = flags
        self.closedDays = []
    }

    private init(flags: Int, closedDays: Set<CalendarDate>) {
        self.flags = flags
        self.closedDays = closedDays
    }

    /// 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す
    public func withClosedDays<S: Sequence>(_ days: S) -> BusinessCalendar where S.Element == CalendarDate {
        var s = closedDays
        for d in days { s.insert(d) }
        return BusinessCalendar(flags: flags, closedDays: s)
    }

    /// 営業日なら true。祝日を見る設定で範囲外の年は RANGE
    public func isBusinessDay(_ date: CalendarDate) throws -> Bool { do {
        let w = date.weekday
        let m = date.month
        let d = date.day
        if flags & BusinessCalendar.offSat != 0 && w == .saturday { return false }
        if flags & BusinessCalendar.offSun != 0 && w == .sunday { return false }
        if flags & BusinessCalendar.offYearEnd != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) { return false }
        if flags & BusinessCalendar.offBank != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3)) { return false }
        if flags & BusinessCalendar.offHoliday != 0, try Holidays.isHoliday(date) { return false }
        return !closedDays.contains(date)
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, [date])
        }
    }

    private func step(_ from: CalendarDate, _ dir: Int) throws -> CalendarDate {
        var d = from
        for _ in 0..<BusinessCalendar.maxConsecutiveOff {
            d = d.plusDays(dir)
            if d.year < 1 || d.year > 9999 {
                throw HikariKitDateError(.range, "日付が範囲外になりました", errorCode: DatesErrorCodes.dateOutOfRange)
            }
            if try isBusinessDay(d) { return d }
        }
        throw HikariKitDateError(.invalid, "営業日が見つかりません（休みが続きすぎます）", errorCode: DatesErrorCodes.noBusinessDay)
    }

    /// n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）
    public func addBusinessDays(_ date: CalendarDate, _ n: Int) throws -> CalendarDate { do {
        let s = n >= 0 ? 1 : -1
        var d = date
        var i = 0
        let cnt = n >= 0 ? n : -n
        while i < cnt {
            d = try step(d, s)
            i += 1
        }
        return d
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, [date, n])
        }
    }

    /// 休みの日を営業日に寄せる。営業日ならそのまま
    public func adjust(_ date: CalendarDate, _ mode: Adjust) throws -> CalendarDate { do {
        if mode == .none { return date }
        if try isBusinessDay(date) { return date }
        switch mode {
        case .following:
            return try step(date, 1)
        case .preceding:
            return try step(date, -1)
        case .modifiedFollowing:
            let f = try step(date, 1)
            return f.month == date.month ? f : try step(date, -1)
        case .modifiedPreceding, .none:   // .none は上で返している
            let p = try step(date, -1)
            return p.month == date.month ? p : try step(date, 1)
        }
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_ADJUST, [date, mode])
        }
    }

    /// from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）
    public func countBusinessDays(from: CalendarDate, to: CalendarDate) throws -> Int { do {
        var a = from
        var b = to
        var sign = 1
        if a > b {
            swap(&a, &b)
            sign = -1
        }
        var c = 0
        let days = a.days(until: b)
        var d = a
        for _ in 0...days {
            if try isBusinessDay(d) { c += 1 }
            d = d.plusDays(1)
        }
        return c * sign
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, [from, to])
        }
    }

    /// 締め日・支払日の計算（例: 20日締め翌月10日払い）。
    ///
    /// - Parameters:
    ///   - date: 取引日（納品日・請求日など）
    ///   - closingDay: 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
    ///   - monthsAfter: 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
    ///   - payDay: 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
    ///   - mode: 支払日が休みのときの寄せ方
    public func paymentDate(_ date: CalendarDate, closingDay: Int, monthsAfter: Int, payDay: Int,
                            mode: Adjust) throws -> CalendarDate { do {
        if closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120 {
            throw HikariKitDateError(.invalid, "締め日・支払日の指定が不正です", errorCode: DatesErrorCodes.badPaymentTerms)
        }
        var y = date.year
        var m = date.month
        let len = date.lengthOfMonth
        let close = (closingDay == 0 || closingDay > len) ? len : closingDay
        var add = monthsAfter
        if date.day > close { add += 1 }
        let total = y * 12 + (m - 1) + add
        y = total / 12
        m = total % 12 + 1
        if y > 9999 {
            throw HikariKitDateError(.range, "日付が範囲外になりました", errorCode: DatesErrorCodes.dateOutOfRange)
        }
        let ml = CalendarDate.daysInMonth(year: y, month: m)
        let pd = (payDay == 0 || payDay > ml) ? ml : payDay
        return try adjust(CalendarDate(unchecked: y, m, pd), mode)
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, [date, closingDay, monthsAfter, payDay, mode])
        }
    }

    /// その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
    /// n=0 や、その月の営業日の数を超える n は INVALID。
    public func nthBusinessDayOfMonth(year: Int, month: Int, n: Int) throws -> CalendarDate { do {
        if n == 0 || month < 1 || month > 12 {
            throw HikariKitDateError(.invalid, "n または月が不正です", errorCode: DatesErrorCodes.badNthOrMonth)
        }
        if year < 1 || year > 9999 {
            throw HikariKitDateError(.range, "年が範囲外です（1〜9999）", errorCode: DatesErrorCodes.yearOutOfRange)
        }
        let len = CalendarDate.daysInMonth(year: year, month: month)
        var count = 0
        let target = n >= 0 ? n : -n
        for i in 1...len {
            let d = CalendarDate(unchecked: year, month, n > 0 ? i : len + 1 - i)
            if try isBusinessDay(d) {
                count += 1
                if count == target { return d }
            }
        }
        throw HikariKitDateError(.invalid, "\(year)年\(month)月の営業日は \(count) 日しかありません", errorCode: DatesErrorCodes.notEnoughBusinessDays)
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, [year, month, n])
        }
    }

    /// その月の最初の営業日
    public func firstBusinessDayOfMonth(year: Int, month: Int) throws -> CalendarDate {
        try nthBusinessDayOfMonth(year: year, month: month, n: 1)
    }

    /// その月の最後の営業日（月末の営業日）
    public func lastBusinessDayOfMonth(year: Int, month: Int) throws -> CalendarDate {
        try nthBusinessDayOfMonth(year: year, month: month, n: -1)
    }
}
