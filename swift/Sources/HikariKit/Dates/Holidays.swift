/// 日本の祝日・休日。
///
/// 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
/// 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
///
/// 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
public enum Holidays {

    public static let minYear = 1955
    public static let maxYear = 2099

    private static let furikaeStart = CalendarDate(unchecked: 1973, 4, 12)
    private static let kokuminStart = CalendarDate(unchecked: 1985, 12, 27)
    private static let law2007 = CalendarDate(unchecked: 2007, 1, 1)

    /// 祝日・休日の名称。祝日でなければ nil。範囲外は RANGE
    public static func nameOf(_ date: CalendarDate) throws -> String? { do {
        try checkRange(date)
        if let name = national(date) {
            return name
        }
        // 振替休日
        if !(date < law2007.plusDays(1)) {
            var k = date.plusDays(-1)
            while national(k) != nil {
                if k.weekday == .sunday && !(k < law2007) {
                    return "休日"
                }
                k = k.plusDays(-1)
            }
        }
        let prev = date.plusDays(-1)
        if !(prev < furikaeStart) && prev < law2007 && prev.weekday == .sunday && national(prev) != nil {
            return "休日"
        }
        // 国民の休日
        if !(date < kokuminStart) && national(prev) != nil && national(date.plusDays(1)) != nil {
            if !(date < law2007) || date.weekday != .sunday {
                return "休日"
            }
        }
        return nil
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_HOLIDAYS_NAME_OF, [date])
        }
    }

    /// 祝日・休日なら true。範囲外は RANGE
    public static func isHoliday(_ date: CalendarDate) throws -> Bool { do {
        return try nameOf(date) != nil
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_HOLIDAYS_IS_HOLIDAY, [date])
        }
    }

    private static func checkRange(_ date: CalendarDate) throws {
        if date.year < minYear || date.year > maxYear {
            throw HikariKitDateError(.range, "祝日は \(minYear)〜\(maxYear) 年だけ扱えます", errorCode: DatesErrorCodes.holidayYearOutOfRange)
        }
    }

    /// その月の第 n 月曜日の日
    private static func nthMonday(_ y: Int, _ m: Int, _ n: Int) -> Int {
        let first = CalendarDate(unchecked: y, m, 1).weekday.rawValue // 月曜 = 0
        return 1 + (7 - first) % 7 + 7 * (n - 1)
    }

    /// 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
    /// 浮動小数点を避け、小数 6 桁の固定小数点（100 万倍）で計算する。
    static func vernalEquinox(_ y: Int) -> Int {
        if y <= 1979 {
            return (20_835_700 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1983) / 4)) / 1_000_000
        }
        return (20_843_100 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1980) / 4)) / 1_000_000
    }

    /// 秋分日
    static func autumnalEquinox(_ y: Int) -> Int {
        if y <= 1979 {
            return (23_258_800 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1983) / 4)) / 1_000_000
        }
        return (23_248_800 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1980) / 4)) / 1_000_000
    }

    /// 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は nil
    private static func national(_ date: CalendarDate) -> String? {
        let y = date.year   // 呼び出し側（nameOf）が範囲を確かめた日付とその前後 1 日だけを渡す
        let d = date.day
        switch date.month {
        case 1:
            if d == 1 { return "元日" }
            if y <= 1999 ? d == 15 : d == nthMonday(y, 1, 2) { return "成人の日" }
        case 2:
            if d == 11 && y >= 1967 { return "建国記念の日" }
            if d == 23 && y >= 2020 { return "天皇誕生日" }
            if y == 1989 && d == 24 { return "大喪の礼" }
        case 3:
            if d == vernalEquinox(y) { return "春分の日" }
        case 4:
            if d == 29 {
                return y <= 1988 ? "天皇誕生日" : (y <= 2006 ? "みどりの日" : "昭和の日")
            }
            if y == 1959 && d == 10 { return "結婚の儀" }
        case 5:
            if d == 3 { return "憲法記念日" }
            if d == 4 && y >= 2007 { return "みどりの日" }
            if d == 5 { return "こどもの日" }
            if y == 2019 && d == 1 { return "休日（祝日扱い）" }
        case 6:
            if y == 1993 && d == 9 { return "結婚の儀" }
        case 7:
            if y == 2020 { return d == 23 ? "海の日" : d == 24 ? "スポーツの日" : nil }
            if y == 2021 { return d == 22 ? "海の日" : d == 23 ? "スポーツの日" : nil }
            if y >= 1996 && y <= 2002 && d == 20 { return "海の日" }
            if y >= 2003 && d == nthMonday(y, 7, 3) { return "海の日" }
        case 8:
            if y == 2020 { return d == 10 ? "山の日" : nil }
            if y == 2021 { return d == 8 ? "山の日" : nil }
            if y >= 2016 && d == 11 { return "山の日" }
        case 9:
            if d == autumnalEquinox(y) { return "秋分の日" }
            if y >= 1966 && y <= 2002 && d == 15 { return "敬老の日" }
            if y >= 2003 && d == nthMonday(y, 9, 3) { return "敬老の日" }
        case 10:
            if y == 2020 || y == 2021 { break } // 五輪の年は 7 月へ移動
            if y >= 1966 && y <= 1999 && d == 10 { return "体育の日" }
            if y >= 2000 && d == nthMonday(y, 10, 2) {
                return y <= 2018 ? "体育の日" : y == 2019 ? "体育の日（スポーツの日）" : "スポーツの日"
            }
            if y == 2019 && d == 22 { return "休日（祝日扱い）" }
        case 11:
            if d == 3 { return "文化の日" }
            if d == 23 { return "勤労感謝の日" }
            if y == 1990 && d == 12 { return "即位礼正殿の儀" }
        default:   // 12 月（月は 1〜12）
            if d == 23 && y >= 1989 && y <= 2018 { return "天皇誕生日" }
        }
        return nil
    }
}
