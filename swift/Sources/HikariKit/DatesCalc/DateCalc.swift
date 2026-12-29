/// 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
///
/// 日付は `CalendarDate` で受け渡す。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
/// 列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。仕様は `docs/dates-ext.md`。
/// 関数 id は `dates.calc.*`・`dates.wareki.era_of` ほか・`dates.ages.school_grade`。
public enum DateCalc {

    // ---- 曜日の番号の付け方
    /// 1=月 … 7=日
    public static let weekdayIso = 0
    /// 0=日 … 6=土
    public static let weekdaySun0 = 1
    // ---- 曜日の名前の書式
    /// 月
    public static let nameShort = 0
    /// 月曜日
    public static let nameLong = 1
    /// Mon
    public static let nameEn3 = 2
    /// Monday
    public static let nameEn = 3
    // ---- 月末の扱い
    /// 丸める（1/31+1か月→2/28）
    public static let endClamp = 0
    /// あふれる（1/31+1か月→3/3）
    public static let endOverflow = 1
    /// 月末を保つ（2/28+1か月→3/31）
    public static let endKeep = 2
    // ---- 2/29 の扱い
    public static let leapFeb28 = 0
    public static let leapMar1 = 1
    // ---- 週の始まり
    public static let weekMon = 0
    public static let weekSun = 1

    private static let stems: [String] = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    private static let branches: [String] = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]

    // ---------------------------------------------------------------- 内部
    static func addMonthsOrd(_ n: Int, _ k: Int, _ mode: Int) throws -> Int {
        if mode != 0 && mode != 1 && mode != 2 { throw DatesCore.invalid("月末の扱いは 0・1・2 です", errorCode: ComErrorCodes.badEnum) }
        let (y, m, d) = DatesCore.fromOrd(n)
        let (y2, m2) = try DatesCore.ymAdd(y, m, k)
        let dm = DatesCore.dim(y2, m2)
        if mode == 1 && d > dm {
            return DatesCore.toOrd(y2, m2, dm) + (d - dm)        // あふれた日数を翌月へ（9999-12 では起きない）
        }
        if mode == 2 && d == DatesCore.dim(y, m) {
            return DatesCore.toOrd(y2, m2, dm)
        }
        return DatesCore.toOrd(y2, m2, min(d, dm))
    }

    private static func diffMonthsOrd(_ a: Int, _ b: Int) throws -> Int {
        if b < a { return -(try diffMonthsOrd(b, a)) }
        let (fy, fm, _) = DatesCore.fromOrd(a)
        let (ty, tm, _) = DatesCore.fromOrd(b)
        let m0 = (ty * 12 + tm) - (fy * 12 + fm)
        return try addMonthsOrd(a, m0, 0) <= b ? m0 : m0 - 1
    }

    /// 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
    private static func weekOffset(_ n: Int, _ start: Int) throws -> Int {
        if start == 0 { return DatesCore.isoWd(n) - 1 }
        if start == 1 { return DatesCore.isoWd(n) % 7 }
        throw DatesCore.invalid("週の始まりは 0（月曜）か 1（日曜）です", errorCode: ComErrorCodes.badEnum)
    }

    private static func needStart(_ sm: Int) throws {
        if sm < 1 || sm > 12 { throw DatesCore.invalid("年度の始まりの月は 1〜12 です", errorCode: DatesCalcErrorCodes.badFiscalStartMonth) }
    }

    /// (年, 月, 年度の最初の月から何か月目か（0〜11）)
    private static func fiscalK(_ n: Int, _ sm: Int) -> (Int, Int, Int) {
        let (y, m, _) = DatesCore.fromOrd(n)
        return (y, m, DatesCore.fmod(m - sm, 12))
    }

    private static func eraByName(_ tok: String) -> EraRow? {
        let u = Array(tok.unicodeScalars)
        for e in DatesCore.eras {
            if tok == e.name { return e }
            if u.count == 1 {
                if u[0] == e.one { return e }
                let v = u[0].value
                if v < 128 {
                    let up = (v >= 97 && v <= 122) ? v - 32 : v
                    if up >= 65 && up <= 90 && up == e.abbr.value { return e }
                }
            }
        }
        return nil
    }

    // ---------------------------------------------------------------- 曜日
    /// 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。
    public static func weekday(_ date: CalendarDate, style: Int = 0) throws -> Int { do {
        let w = DatesCore.isoWd(try DatesCore.ordOf(date))
        if style == 0 { return w }
        if style == 1 { return w % 7 }
        throw DatesCore.invalid("style は 0 か 1 です", errorCode: ComErrorCodes.badEnum)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY, [date, style])
        }
    }

    /// 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。
    public static func weekdayName(_ date: CalendarDate, style: Int = 0) throws -> String { do {
        let w = DatesCore.isoWd(try DatesCore.ordOf(date)) - 1
        let k = String(DatesCore.wdKanji[w])
        switch style {
        case 0: return k
        case 1: return k + "曜日"
        case 2: return DatesCore.wdEn3[w]
        case 3: return DatesCore.wdEn[w]
        default: throw DatesCore.invalid("style は 0〜3 です", errorCode: ComErrorCodes.badEnum)
        }
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY_NAME, [date, style])
        }
    }

    /// 土曜か日曜か
    public static func isWeekend(_ date: CalendarDate) throws -> Bool { do {
        return DatesCore.isoWd(try DatesCore.ordOf(date)) >= 6
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_IS_WEEKEND, [date])
        }
    }

    /// その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。
    public static func nextWeekday(_ date: CalendarDate, _ weekday: Int, include: Bool = false) throws -> CalendarDate { do {
        let n = try DatesCore.ordOf(date)
        if weekday < 1 || weekday > 7 { throw DatesCore.invalid("曜日は 1〜7 です", errorCode: ComErrorCodes.badEnum) }
        var delta = DatesCore.fmod(weekday - DatesCore.isoWd(n), 7)
        if delta == 0 && !include { delta = 7 }
        return try DatesCore.dateOf(n + delta)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_NEXT_WEEKDAY, [date, weekday, include])
        }
    }

    /// その日より前の最初の ○曜日
    public static func prevWeekday(_ date: CalendarDate, _ weekday: Int, include: Bool = false) throws -> CalendarDate { do {
        let n = try DatesCore.ordOf(date)
        if weekday < 1 || weekday > 7 { throw DatesCore.invalid("曜日は 1〜7 です", errorCode: ComErrorCodes.badEnum) }
        var delta = DatesCore.fmod(DatesCore.isoWd(n) - weekday, 7)
        if delta == 0 && !include { delta = 7 }
        return try DatesCore.dateOf(n - delta)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_PREV_WEEKDAY, [date, weekday, include])
        }
    }

    /// 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。
    public static func nthWeekday(year: Int, month: Int, n: Int, weekday: Int) throws -> CalendarDate { do {
        try DatesCore.needMonth(month)
        if weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5 {
            throw DatesCore.invalid("n か曜日が範囲外です", errorCode: DatesCalcErrorCodes.badNthOrWeekday)
        }
        try DatesCore.needYear(year)
        let first = DatesCore.toOrd(year, month, 1)
        let dm = DatesCore.dim(year, month)
        let day: Int
        if n > 0 {
            day = 1 + DatesCore.fmod(weekday - DatesCore.isoWd(first), 7) + 7 * (n - 1)
        } else {
            day = dm - DatesCore.fmod(DatesCore.isoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1)
        }
        if day < 1 || day > dm { throw DatesCore.invalid("その月に該当の日がありません", errorCode: DatesCalcErrorCodes.noSuchWeekdayInMonth) }
        return try DatesCore.dateOf(first + day - 1)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_NTH_WEEKDAY, [year, month, n, weekday])
        }
    }

    // ---------------------------------------------------------------- 足し引き
    /// n 日後（負なら前）
    public static func addDays(_ date: CalendarDate, _ n: Int) throws -> CalendarDate { do {
        return try DatesCore.dateOf(try DatesCore.add(try DatesCore.ordOf(date), n))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_DAYS, [date, n])
        }
    }

    /// n 週間後
    public static func addWeeks(_ date: CalendarDate, _ n: Int) throws -> CalendarDate { do {
        return try DatesCore.dateOf(try DatesCore.add(try DatesCore.ordOf(date), try DatesCore.mul(7, n)))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_WEEKS, [date, n])
        }
    }

    /// n か月後。endMode は 0 丸める・1 あふれる・2 月末を保つ。
    public static func addMonths(_ date: CalendarDate, _ n: Int, endMode: Int = 0) throws -> CalendarDate { do {
        return try DatesCore.dateOf(try addMonthsOrd(try DatesCore.ordOf(date), n, endMode))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_MONTHS, [date, n, endMode])
        }
    }

    /// 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。
    public static func addYears(_ date: CalendarDate, _ n: Int, leapMode: Int = 0) throws -> CalendarDate { do {
        if leapMode != 0 && leapMode != 1 { throw DatesCore.invalid("leapMode は 0 か 1 です", errorCode: ComErrorCodes.badEnum) }
        let (y, m, d) = DatesCore.fromOrd(try DatesCore.ordOf(date))
        let y2 = try DatesCore.add(y, n)
        try DatesCore.needYear(y2)
        if m == 2 && d == 29 && !DatesCore.isLeap(y2) {
            return try DatesCore.dateOf(leapMode == 0 ? DatesCore.toOrd(y2, 2, 28) : DatesCore.toOrd(y2, 3, 1))
        }
        return try DatesCore.dateOf(DatesCore.toOrd(y2, m, d))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_YEARS, [date, n, leapMode])
        }
    }

    /// 年・月・日をまとめて足す（先に年月、あとで日）
    public static func addYmd(_ date: CalendarDate, years: Int, months: Int, days: Int, endMode: Int = 0) throws -> CalendarDate { do {
        let tot = try DatesCore.add(try DatesCore.mul(years, 12), months)
        let r = try addMonthsOrd(try DatesCore.ordOf(date), tot, endMode)
        return try DatesCore.dateOf(try DatesCore.add(r, days))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_YMD, [date, years, months, days, endMode])
        }
    }

    // ---------------------------------------------------------------- 差
    /// 日数の差（to - from）
    public static func diffDays(_ from: CalendarDate, _ to: CalendarDate) throws -> Int { do {
        return try DatesCore.ordOf(to) - DatesCore.ordOf(from)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_DAYS, [from, to])
        }
    }

    /// 週数の差（0 の方へ切り捨て）
    public static func diffWeeks(_ from: CalendarDate, _ to: CalendarDate) throws -> Int { do {
        return DatesCore.tdiv(try DatesCore.ordOf(to) - DatesCore.ordOf(from), 7)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_WEEKS, [from, to])
        }
    }

    /// 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。
    public static func diffMonths(_ from: CalendarDate, _ to: CalendarDate) throws -> Int { do {
        return try diffMonthsOrd(try DatesCore.ordOf(from), try DatesCore.ordOf(to))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_MONTHS, [from, to])
        }
    }

    /// 満の年数（0 の方へ切り捨て）
    public static func diffYears(_ from: CalendarDate, _ to: CalendarDate) throws -> Int { do {
        return DatesCore.tdiv(try diffMonthsOrd(try DatesCore.ordOf(from), try DatesCore.ordOf(to)), 12)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEARS, [from, to])
        }
    }

    /// `[年, 月, 日]`。to が from より前なら INVALID。
    public static func diffYmd(_ from: CalendarDate, _ to: CalendarDate) throws -> [Int] { do {
        let a = try DatesCore.ordOf(from), b = try DatesCore.ordOf(to)
        if b < a { throw DatesCore.invalid("終了日が開始日より前です", errorCode: DatesCalcErrorCodes.endBeforeStart) }
        let m = try diffMonthsOrd(a, b)
        let base = try addMonthsOrd(a, m, 0)
        return [m / 12, m % 12, b - base]
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_YMD, [from, to])
        }
    }

    // ---------------------------------------------------------------- 月・年
    /// 月の初日
    public static func firstOfMonth(_ date: CalendarDate) throws -> CalendarDate { do {
        let (y, m, _) = DatesCore.fromOrd(try DatesCore.ordOf(date))
        return try DatesCore.dateOf(DatesCore.toOrd(y, m, 1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FIRST_OF_MONTH, [date])
        }
    }

    /// 月末日
    public static func endOfMonth(_ date: CalendarDate) throws -> CalendarDate { do {
        let (y, m, _) = DatesCore.fromOrd(try DatesCore.ordOf(date))
        return try DatesCore.dateOf(DatesCore.toOrd(y, m, DatesCore.dim(y, m)))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_END_OF_MONTH, [date])
        }
    }

    /// その月の日数
    public static func daysInMonth(year: Int, month: Int) throws -> Int { do {
        try DatesCore.needMonth(month)
        try DatesCore.needYear(year)
        return DatesCore.dim(year, month)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DAYS_IN_MONTH, [year, month])
        }
    }

    /// うるう年か（1〜9999 年）
    public static func isLeapYear(_ year: Int) throws -> Bool { do {
        try DatesCore.needYear(year)
        return DatesCore.isLeap(year)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_IS_LEAP_YEAR, [year])
        }
    }

    /// 年の何日目か（1 月 1 日が 1）
    public static func dayOfYear(_ date: CalendarDate) throws -> Int { do {
        let n = try DatesCore.ordOf(date)
        let (y, _, _) = DatesCore.fromOrd(n)
        return n - DatesCore.toOrd(y, 1, 1) + 1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DAY_OF_YEAR, [date])
        }
    }

    /// 年月（YYYY-MM）に n か月を足す
    public static func addYearMonth(_ ym: String, _ n: Int) throws -> String { do {
        let (y, m) = try DatesCore.parseYm(ym)
        let (y2, m2) = try DatesCore.ymAdd(y, m, n)
        return DatesCore.fmtYm(y2, m2)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ADD_YEAR_MONTH, [ym, n])
        }
    }

    /// 年月の差（to - from の月数）
    public static func diffYearMonth(_ fromYm: String, _ toYm: String) throws -> Int { do {
        let (fy, fm) = try DatesCore.parseYm(fromYm)
        let (ty, tm) = try DatesCore.parseYm(toYm)
        return (ty * 12 + tm) - (fy * 12 + fm)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEAR_MONTH, [fromYm, toYm])
        }
    }

    /// 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。
    public static func listYearMonths(_ fromYm: String, _ toYm: String) throws -> [String] { do {
        let (fy, fm) = try DatesCore.parseYm(fromYm)
        let (ty, tm) = try DatesCore.parseYm(toYm)
        let cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1
        if cnt <= 0 { return [] }
        if cnt > DatesCore.listLimit { throw DatesCore.rangeError("一覧が 3,700 個を超えます", errorCode: DatesCalcErrorCodes.listTooLong) }
        var out: [String] = []
        for i in 0..<cnt {
            let (y, m) = try DatesCore.ymAdd(fy, fm, i)
            out.append(DatesCore.fmtYm(y, m))
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_LIST_YEAR_MONTHS, [fromYm, toYm])
        }
    }

    // ---------------------------------------------------------------- 週
    /// その週の初日（start 0 月曜始まり・1 日曜始まり）
    public static func weekStart(_ date: CalendarDate, start: Int = 0) throws -> CalendarDate { do {
        let n = try DatesCore.ordOf(date)
        return try DatesCore.dateOf(n - (try weekOffset(n, start)))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_WEEK_START, [date, start])
        }
    }

    /// その週の末日
    public static func weekEnd(_ date: CalendarDate, start: Int = 0) throws -> CalendarDate { do {
        let n = try DatesCore.ordOf(date)
        return try DatesCore.dateOf(n - (try weekOffset(n, start)) + 6)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_WEEK_END, [date, start])
        }
    }

    /// ISO 週番号（1〜53）
    public static func isoWeek(_ date: CalendarDate) throws -> Int { do {
        let n = try DatesCore.ordOf(date)
        let th = n - DatesCore.isoWd(n) + 4          // その週の木曜日
        let (y, _, _) = DatesCore.fromOrd(th)
        return (th - DatesCore.toOrd(y, 1, 1)) / 7 + 1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK, [date])
        }
    }

    /// ISO 週の年
    public static func isoWeekYear(_ date: CalendarDate) throws -> Int { do {
        let n = try DatesCore.ordOf(date)
        let th = n - DatesCore.isoWd(n) + 4
        return DatesCore.fromOrd(th).0
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK_YEAR, [date])
        }
    }

    /// 1 日を含む週を第 1 週として、何週目か。
    public static func weekOfMonth(_ date: CalendarDate, start: Int = 0) throws -> Int { do {
        let (y, m, d) = DatesCore.fromOrd(try DatesCore.ordOf(date))
        let off = try weekOffset(DatesCore.toOrd(y, m, 1), start)
        return (off + d - 1) / 7 + 1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_WEEK_OF_MONTH, [date, start])
        }
    }

    // ---------------------------------------------------------------- 年度・期
    /// 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。
    public static func fiscalYear(_ date: CalendarDate, startMonth: Int = 4) throws -> Int { do {
        try needStart(startMonth)
        let (y, m, _) = DatesCore.fromOrd(try DatesCore.ordOf(date))
        return m >= startMonth ? y : y - 1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR, [date, startMonth])
        }
    }

    /// 年度の初日
    public static func fiscalYearStart(_ fiscalYear: Int, startMonth: Int = 4) throws -> CalendarDate { do {
        try needStart(startMonth)
        try DatesCore.needYear(fiscalYear)
        return try DatesCore.dateOf(DatesCore.toOrd(fiscalYear, startMonth, 1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_START, [fiscalYear, startMonth])
        }
    }

    /// 年度の末日
    public static func fiscalYearEnd(_ fiscalYear: Int, startMonth: Int = 4) throws -> CalendarDate { do {
        try needStart(startMonth)
        try DatesCore.needYear(fiscalYear)
        if startMonth == 1 { return try DatesCore.dateOf(DatesCore.toOrd(fiscalYear, 12, 31)) }
        try DatesCore.needYear(fiscalYear + 1)
        return try DatesCore.dateOf(DatesCore.toOrd(fiscalYear + 1, startMonth, 1) - 1)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_END, [fiscalYear, startMonth])
        }
    }

    /// 四半期（1〜4）
    public static func fiscalQuarter(_ date: CalendarDate, startMonth: Int = 4) throws -> Int { do {
        try needStart(startMonth)
        return fiscalK(try DatesCore.ordOf(date), startMonth).2 / 3 + 1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FISCAL_QUARTER, [date, startMonth])
        }
    }

    /// 四半期の初日
    public static func quarterStart(_ date: CalendarDate, startMonth: Int = 4) throws -> CalendarDate { do {
        try needStart(startMonth)
        let (y, m, k) = fiscalK(try DatesCore.ordOf(date), startMonth)
        let (y2, m2) = try DatesCore.ymAdd(y, m, -(k % 3))
        return try DatesCore.dateOf(DatesCore.toOrd(y2, m2, 1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_QUARTER_START, [date, startMonth])
        }
    }

    /// 四半期の末日
    public static func quarterEnd(_ date: CalendarDate, startMonth: Int = 4) throws -> CalendarDate { do {
        try needStart(startMonth)
        let (y, m, k) = fiscalK(try DatesCore.ordOf(date), startMonth)
        let (y2, m2) = try DatesCore.ymAdd(y, m, 3 - (k % 3))          // 次の四半期の最初の月
        return try DatesCore.dateOf(DatesCore.toOrd(y2, m2, 1) - 1)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_QUARTER_END, [date, startMonth])
        }
    }

    /// 1 上期・2 下期。
    public static func fiscalHalf(_ date: CalendarDate, startMonth: Int = 4) throws -> Int { do {
        try needStart(startMonth)
        return fiscalK(try DatesCore.ordOf(date), startMonth).2 < 6 ? 1 : 2
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_FISCAL_HALF, [date, startMonth])
        }
    }

    // ---------------------------------------------------------------- 期間
    /// 2 つの期間（両端を含む）が重なるか
    public static func overlaps(_ aFrom: CalendarDate, _ aTo: CalendarDate, _ bFrom: CalendarDate, _ bTo: CalendarDate) throws -> Bool { do {
        let af = try DatesCore.ordOf(aFrom), at = try DatesCore.ordOf(aTo)
        let bf = try DatesCore.ordOf(bFrom), bt = try DatesCore.ordOf(bTo)
        if af > at || bf > bt { throw DatesCore.invalid("期間の始めが終わりより後です", errorCode: DatesCalcErrorCodes.periodReversed) }
        return max(af, bf) <= min(at, bt)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_OVERLAPS, [aFrom, aTo, bFrom, bTo])
        }
    }

    /// 重なる日数
    public static func overlapDays(_ aFrom: CalendarDate, _ aTo: CalendarDate, _ bFrom: CalendarDate, _ bTo: CalendarDate) throws -> Int { do {
        let af = try DatesCore.ordOf(aFrom), at = try DatesCore.ordOf(aTo)
        let bf = try DatesCore.ordOf(bFrom), bt = try DatesCore.ordOf(bTo)
        if af > at || bf > bt { throw DatesCore.invalid("期間の始めが終わりより後です", errorCode: DatesCalcErrorCodes.periodReversed) }
        return max(0, min(at, bt) - max(af, bf) + 1)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_OVERLAP_DAYS, [aFrom, aTo, bFrom, bTo])
        }
    }

    /// 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE。
    public static func listDays(_ from: CalendarDate, _ to: CalendarDate, weekdays: Int = 127) throws -> [CalendarDate] { do {
        let f = try DatesCore.ordOf(from), t = try DatesCore.ordOf(to)
        if weekdays < 1 || weekdays > 127 { throw DatesCore.invalid("weekdays は 1〜127 です", errorCode: DatesCalcErrorCodes.badWeekdayMask) }
        var out: [CalendarDate] = []
        var n = f
        while n <= t {
            if weekdays & (1 << (DatesCore.isoWd(n) - 1)) != 0 {
                out.append(try DatesCore.dateOf(n))
                if out.count > DatesCore.listLimit { throw DatesCore.rangeError("一覧が 3,700 個を超えます", errorCode: DatesCalcErrorCodes.listTooLong) }
            }
            n += 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_LIST_DAYS, [from, to, weekdays])
        }
    }

    /// `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。
    public static func isValidDate(_ text: String) -> Bool {
        (try? DatesCore.parseIso(text)) != nil
    }

    // ---------------------------------------------------------------- 暦の周辺
    /// 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。
    public static func eraOf(_ date: CalendarDate) throws -> String { do {
        return try DatesCore.eraOfOrd(try DatesCore.ordOf(date)).name
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_ERA_OF, [date])
        }
    }

    /// 元号の年（元年は 1）。
    public static func eraYear(_ date: CalendarDate) throws -> Int { do {
        return try DatesCore.eraParts(try DatesCore.ordOf(date)).1
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_ERA_YEAR, [date])
        }
    }

    /// 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）。
    public static func eras() -> [[String]] {
        DatesCore.eras.map { [$0.name, String($0.abbr), DatesCore.fmtDate($0.start), $0.end.map { DatesCore.fmtDate($0) } ?? ""] }
    }

    /// 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。
    public static func toSeireki(_ era: String, _ year: Int) throws -> Int { do {
        guard let e = eraByName(era), year >= 1 else { throw DatesCore.invalid("元号か年が不正です", errorCode: DatesCalcErrorCodes.badEraNameOrYear) }
        let gy = try DatesCore.add(DatesCore.fromOrd(e.start).0, year - 1)
        if let end = e.end, gy > DatesCore.fromOrd(end).0 { throw DatesCore.invalid("その元号にない年です", errorCode: DatesCalcErrorCodes.noSuchEraYear) }
        if gy < DatesCore.warekiMinYear || gy > DatesCore.warekiMaxYear {
            throw DatesCore.rangeError("和暦は 1873〜2099 年だけです", errorCode: DatesErrorCodes.warekiOutOfRange)
        }
        return gy
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_TO_SEIREKI, [era, year])
        }
    }

    // ---- 元号の番号つきの和暦（元号の番号は DatesCore.eras の並び順 + 1。1 明治・2 大正・3 昭和・4 平成・5 令和）
    /// 元号の切り替わりのルール: 法律どおり、改元の日に切り替える。
    public static let eraRuleLaw = 0
    /// 元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま。
    public static let eraRuleFiscal = 1

    /// 半角数字 `width` けたを確かめ、(元号の番号, 年) を返す。
    private static func splitCode(_ text: String, _ width: Int) throws -> (Int, Int) {
        let u = Array(text.unicodeScalars)
        if u.count != width || !u.allSatisfy({ $0.value >= 48 && $0.value <= 57 }) {
            throw DatesCore.parseError("半角数字 \(width) けたで書いてください", errorCode: DatesCalcErrorCodes.codeDigits)
        }
        let g = Int(u[0].value) - 48
        let yy = (Int(u[1].value) - 48) * 10 + Int(u[2].value) - 48
        if g < 1 || g > 5 || yy < 1 { throw DatesCore.invalid("元号の番号（1〜5）か年が不正です", errorCode: DatesCalcErrorCodes.badEraNumberOrYear) }
        return (g, yy)
    }

    private static func needRule(_ rule: Int) throws -> Int {
        if rule != 0 && rule != 1 { throw DatesCore.invalid("rule は 0（法律どおり）か 1（年度で切り替え）です", errorCode: ComErrorCodes.badEnum) }
        return rule
    }

    /// 改元の日 `start`（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。
    private static func fiscalFirstYear(_ start: Int) -> Int {
        let (y, m, d) = DatesCore.fromOrd(start)
        return (m < 4 || (m == 4 && d == 1)) ? y : y + 1
    }

    /// 元号 `g` の、ルールでの (最初の年, 最後の年 or nil)。
    private static func eraYears(_ g: Int, _ rule: Int) -> (Int, Int?) {
        let e = DatesCore.eras[g - 1]
        if rule == 0 { return (DatesCore.fromOrd(e.start).0, e.end.map { DatesCore.fromOrd($0).0 }) }
        return (fiscalFirstYear(e.start), g == DatesCore.eras.count ? nil : fiscalFirstYear(DatesCore.eras[g].start))
    }

    private static func codeYear(_ g: Int, _ yy: Int, _ rule: Int) throws -> Int {
        let (first, last) = eraYears(g, rule)
        let gy = DatesCore.fromOrd(DatesCore.eras[g - 1].start).0 + yy - 1
        if gy < first || (last != nil && gy > last!) { throw DatesCore.invalid("その元号にない年です", errorCode: DatesCalcErrorCodes.noSuchEraYear) }
        if gy < DatesCore.warekiMinYear || gy > DatesCore.warekiMaxYear {
            throw DatesCore.rangeError("和暦は 1873〜2099 年だけです", errorCode: DatesErrorCodes.warekiOutOfRange)
        }
        return gy
    }

    /// 通日 `n` の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。
    private static func eraIndex(_ n: Int, _ rule: Int) throws -> Int {
        _ = try DatesCore.eraOfOrd(n)                              // 範囲の確かめ
        var n = n
        if rule == 1 {
            let (y, m, _) = DatesCore.fromOrd(n)
            n = DatesCore.toOrd(m >= 4 ? y : y - 1, 4, 1)         // 年度の初日
        }
        var g = 1
        for (k, e) in DatesCore.eras.enumerated() where n >= e.start { g = k + 1 }
        return g
    }

    private static func eraIndexYear(_ n: Int, _ rule: Int) throws -> (Int, Int) {
        let g = try eraIndex(n, rule)
        return (g, DatesCore.fromOrd(n).0 - DatesCore.fromOrd(DatesCore.eras[g - 1].start).0 + 1)
    }

    private static func pad2(_ v: Int) -> String { v < 10 ? "0\(v)" : "\(v)" }

    /// 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。
    ///
    /// 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。`rule` は 0 法律どおり・1 年度で切り替え
    /// （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
    /// 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
    public static func yearFromCode(_ text: String, rule: Int = 0) throws -> Int { do {
        let (g, yy) = try splitCode(text, 3)
        return try codeYear(g, yy, try needRule(rule))
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_YEAR_FROM_CODE, [text, rule])
        }
    }

    /// 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。
    ///
    /// 年までは `yearFromCode` と同じ決まり。存在しない日や、そのルールでその元号にならない日
    /// （rule 0 の `"4310501"` = 平成 31 年 5 月 1 日 など）は INVALID。
    public static func fromCode(_ text: String, rule: Int = 0) throws -> CalendarDate { do {
        let (g, yy) = try splitCode(text, 7)
        let r = try needRule(rule)
        let gy = try codeYear(g, yy, r)
        let u = Array(text.unicodeScalars).map { Int($0.value) - 48 }
        let m = u[3] * 10 + u[4], d = u[5] * 10 + u[6]
        if m < 1 || m > 12 || d < 1 || d > DatesCore.dim(gy, m) { throw DatesCore.invalid("存在しない日です", errorCode: ComErrorCodes.noSuchDate) }
        let n = DatesCore.toOrd(gy, m, d)
        if try eraIndex(n, r) != g { throw DatesCore.invalid("その元号の期間にない日です", errorCode: DatesErrorCodes.outsideEra) }
        return try DatesCore.dateOf(n)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_FROM_CODE, [text, rule])
        }
    }

    /// 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。
    /// 1873-01-01〜2099-12-31 の外は RANGE（`rule` より先）。
    public static func toCode(_ date: CalendarDate, rule: Int = 0) throws -> String { do {
        let n = try DatesCore.ordOf(date)
        _ = try DatesCore.eraOfOrd(n)                              // 1873〜2099 年の外は RANGE（rule より先）
        let r = try needRule(rule)
        let (g, yy) = try eraIndexYear(n, r)
        let (_, m, d) = DatesCore.fromOrd(n)
        return "\(g)\(pad2(yy))\(pad2(m))\(pad2(d))"
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_TO_CODE, [date, rule])
        }
    }

    /// 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
    /// 決まりは `fromCode` と同じ。
    public static func codeToYmd(_ text: String, rule: Int = 0) throws -> String { do {
        let (y, m, d) = DatesCore.fromOrd(try DatesCore.ordOf(try fromCode(text, rule: rule)))
        return "\(pad2(y / 100))\(pad2(y % 100))\(pad2(m))\(pad2(d))"
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_CODE_TO_YMD, [text, rule])
        }
    }

    /// 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
    /// 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
    public static func ymdToCode(_ text: String, rule: Int = 0) throws -> String { do {
        let u = Array(text.unicodeScalars).map { Int($0.value) - 48 }
        if u.count != 8 || !u.allSatisfy({ $0 >= 0 && $0 <= 9 }) { throw DatesCore.parseError("半角数字 8 けたで書いてください", errorCode: DatesCalcErrorCodes.codeDigits) }
        let y = u[0] * 1000 + u[1] * 100 + u[2] * 10 + u[3]
        let m = u[4] * 10 + u[5], d = u[6] * 10 + u[7]
        if y < 1 || m < 1 || m > 12 || d < 1 || d > DatesCore.dim(y, m) { throw DatesCore.invalid("存在しない日です", errorCode: ComErrorCodes.noSuchDate) }
        return try toCode(try DatesCore.dateOf(DatesCore.toOrd(y, m, d)), rule: rule)
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_YMD_TO_CODE, [text, rule])
        }
    }

    /// 元号の切り替わりのルールを選んで和暦の文字列にする。`style` は `dates.wareki.format` と同じ
    /// （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は `dates.wareki.format` と同じ答え。
    /// 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
    public static func formatWithRule(_ date: CalendarDate, style: Int, rule: Int) throws -> String { do {
        let n = try DatesCore.ordOf(date)
        _ = try DatesCore.eraOfOrd(n)                              // 1873〜2099 年の外は RANGE（style・rule より先）
        if style < 0 || style > 3 { throw DatesCore.invalid("style は 0〜3 です", errorCode: ComErrorCodes.badEnum) }
        let r = try needRule(rule)
        let (g, ey) = try eraIndexYear(n, r)
        let (_, m, d) = DatesCore.fromOrd(n)
        let kanji = DatesCore.eras[g - 1].name, letter = String(DatesCore.eras[g - 1].abbr)
        switch style {
        case 0: return "\(kanji)\(ey == 1 ? "元" : String(ey))年\(m)月\(d)日"
        case 1: return "\(kanji)\(ey)年\(m)月\(d)日"
        case 2: return "\(letter)\(ey).\(m).\(d)"
        default: return "\(letter)\(pad2(ey)).\(pad2(m)).\(pad2(d))"
        }
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_WAREKI_FORMAT_WITH_RULE, [date, style, rule])
        }
    }

    /// 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。
    public static func etoOfYear(_ year: Int) throws -> String { do {
        try DatesCore.needYear(year)
        let i = DatesCore.fmod(year - 4, 60)                      // 4 年が甲子
        return stems[i % 10] + branches[i % 12]
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_YEAR, [year])
        }
    }

    /// 日の干支（60 日の周期。2000-01-01 は戊午）。
    public static func etoOfDay(_ date: CalendarDate) throws -> String { do {
        let n = try DatesCore.ordOf(date)
        let i = DatesCore.fmod(n + 1721425 + 49, 60)           // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
        return stems[i % 10] + branches[i % 12]
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_DAY, [date])
        }
    }

    /// 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。
    public static func schoolGrade(birth: CalendarDate, on: CalendarDate) throws -> Int { do {
        let b = try DatesCore.ordOf(birth), o = try DatesCore.ordOf(on)
        if o < b { throw DatesCore.invalid("基準日が生年月日より前です", errorCode: DatesErrorCodes.baseBeforeBirth) }
        let (by, bm, bd) = DatesCore.fromOrd(b)
        let (oy, om, _) = DatesCore.fromOrd(o)
        let schoolYear = om >= 4 ? oy : oy - 1
        let entry = (bm < 4 || (bm == 4 && bd <= 1)) ? by + 6 : by + 7
        let g = schoolYear - entry + 1
        if g < 1 { return 0 }
        return g > 12 ? 13 : g
        } catch let lookError {
            throw lookAt(lookError, DatesCalcErrorCodes.LOOK_AGES_SCHOOL_GRADE, [birth, on])
        }
    }
}
