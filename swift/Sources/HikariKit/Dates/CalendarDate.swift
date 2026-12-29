// 年月日だけを持つ日付の値型。時刻・タイムゾーンに左右されない（Foundation の Date は使わない）。

/// 曜日（月曜 = 0 … 日曜 = 6）
public enum Weekday: Int {
    case monday = 0, tuesday, wednesday, thursday, friday, saturday, sunday
}

/// 日付モジュールのエラー。`kind` で原因の種類が分かる（Java の HikariKitDateException.Kind と対応）。
public struct HikariKitDateError: Error, CustomStringConvertible {
    /// 原因の種類
    public enum Kind: String {
        /// 対応範囲の外
        case range = "RANGE"
        /// 存在しない日付・元号の期間外・不正な引数
        case invalid = "INVALID"
        /// 文字列を読み取れない
        case parse = "PARSE"
    }

    public let kind: Kind
    public internal(set) var message: String
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ kind: Kind, _ message: String, errorCode: String? = nil) {
        self.kind = kind
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.errorCode = errorCode
    }

    public var description: String { "\(kind.rawValue): \(message)" }
}

/// 年月日（グレゴリオ暦・先発）。比較できる（Comparable）・辞書のキーにできる（Hashable）。
public struct CalendarDate: Comparable, Hashable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    /// 存在しない日付なら INVALID
    public init(year: Int, month: Int, day: Int) throws {
        guard month >= 1, month <= 12, day >= 1, day <= CalendarDate.daysInMonth(year: year, month: month) else {
            throw HikariKitDateError(.invalid, "存在しない日付です", errorCode: ComErrorCodes.noSuchDate)
        }
        self.year = year
        self.month = month
        self.day = day
    }

    /// "2026-12-09" の形から。読めなければ PARSE、存在しない日付なら INVALID
    public init(iso: String) throws {
        let parts = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else {
            throw HikariKitDateError(.parse, "日付として読めません")
        }
        try self.init(year: y, month: m, day: d)
    }

    /// 検証済みの値から（内部用）
    init(unchecked year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// テスト・定数用。不正な日付なら実行時エラー
    public static func of(_ year: Int, _ month: Int, _ day: Int) -> CalendarDate {
        try! CalendarDate(year: year, month: month, day: day)
    }

    public static func isLeapYear(_ y: Int) -> Bool {
        (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
    }

    public static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2: return isLeapYear(year) ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    /// その月の日数
    public var lengthOfMonth: Int { CalendarDate.daysInMonth(year: year, month: month) }

    /// 1970-01-01 を 0 とした通し日数
    public var epochDay: Int {
        var y = year
        let m = month
        if m <= 2 { y -= 1 }
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /// 通し日数（1970-01-01 = 0）から
    public init(epochDay: Int) {
        let z = epochDay + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        self.year = yoe + era * 400 + (m <= 2 ? 1 : 0)
        self.month = m
        self.day = d
    }

    /// 曜日
    public var weekday: Weekday {
        let e = epochDay + 3 // 1970-01-01 は木曜（月曜 = 0 で 3）
        return Weekday(rawValue: ((e % 7) + 7) % 7)!
    }

    /// n 日後（負なら前）
    public func plusDays(_ n: Int) -> CalendarDate {
        CalendarDate(epochDay: epochDay + n)
    }

    /// 2 つの日付の日数の差（other - self）
    public func days(until other: CalendarDate) -> Int {
        other.epochDay - epochDay
    }

    public static func < (a: CalendarDate, b: CalendarDate) -> Bool {
        if a.year != b.year { return a.year < b.year }
        if a.month != b.month { return a.month < b.month }
        return a.day < b.day
    }

    /// "2026-12-09"（年は 4 桁以上）
    public var description: String {
        "\(pad(year, 4))-\(pad(month, 2))-\(pad(day, 2))"
    }
}

/// 0 埋め（負は先頭に - を付ける）
func pad(_ v: Int, _ width: Int) -> String {
    let s = String(v < 0 ? -v : v)
    let z = s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
    return v < 0 ? "-" + z : z
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitDateError: LookError {
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
