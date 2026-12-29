/// 祝日の一覧（関数 id `dates.holidays.list_year`・`list_range`・`next_holiday`）。1955〜2099 年だけ（外は RANGE）。
public enum HolidayList {

    private static func rows(_ a: Int, _ b: Int) throws -> [[String]] {
        var out: [[String]] = []
        var n = a
        while n <= b {
            if let h = try DatesCore.holidayName(n) {
                out.append([DatesCore.fmtDate(n), h])
                if out.count > DatesCore.listLimit { throw DatesCore.rangeError(errorCode: DatesCalcErrorCodes.listTooLong) }
            }
            n += 1
        }
        return out
    }

    private static func needHolidayYear(_ y: Int) throws {
        if y < DatesCore.holMin || y > DatesCore.holMax { throw DatesCore.rangeError(errorCode: DatesErrorCodes.holidayYearOutOfRange) }
    }

    /// その年の祝日の表 `[[YYYY-MM-DD, 名前], ...]`（振替休日・国民の休日を含む）。
    public static func listYear(_ year: Int) throws -> [[String]] { do {
        try needHolidayYear(year)
        return try rows(DatesCore.toOrd(year, 1, 1), DatesCore.toOrd(year, 12, 31))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_YEAR, [year])
        }
    }

    /// 期間（両端を含む）の祝日の表。
    public static func listRange(_ from: DatesDate, _ to: DatesDate) throws -> [[String]] { do {
        let a = try DatesCore.ordOf(from), b = try DatesCore.ordOf(to)
        try needHolidayYear(DatesCore.fromOrd(a).0)
        try needHolidayYear(DatesCore.fromOrd(b).0)
        return try rows(a, b)
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_RANGE, [from, to])
        }
    }

    /// その日より後の最初の祝日（`[YYYY-MM-DD, 名前]`）。2099 年を超えるなら RANGE。
    public static func nextHoliday(_ date: DatesDate) throws -> [String] { do {
        let n = try DatesCore.ordOf(date)
        try needHolidayYear(DatesCore.fromOrd(n).0)
        let last = DatesCore.toOrd(DatesCore.holMax, 12, 31)
        var c = n + 1
        while c <= last {
            if let h = try DatesCore.holidayName(c) { return [DatesCore.fmtDate(c), h] }
            c += 1
        }
        throw DatesCore.rangeError(errorCode: DatesErrorCodes.holidayYearOutOfRange)
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_HOLIDAYS_NEXT_HOLIDAY, [date])
        }
    }
}
