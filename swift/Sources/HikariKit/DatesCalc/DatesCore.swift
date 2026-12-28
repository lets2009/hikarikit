// 日付の拡充（日付の計算・日付の読み書き・会社のカレンダー・旧暦）の共通の部品。内部用。
//
// 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・Foundation には頼らない）。
// 公開の関数は CalendarDate で受け渡し、境目（ordOf・dateOf）だけで通日と変換する。
// エラーは日付モジュールと同じ HikariKitDateError（kind が RANGE / INVALID / PARSE）。

/// 日付モジュールのエラーの種類（日付の拡充の 4 つのモジュールが共通で使う）
public typealias DatesErrorKind = HikariKitDateError.Kind

/// 日付の拡充の 4 つのモジュールが受け渡す日付の型。`CalendarDate` と同じ型（別名）。
/// 日付の計算モジュール以外は、日付モジュール（`CalendarDate` の定義）を直接は参照せず、この別名を通して使う。
public typealias DatesDate = CalendarDate

/// 元号の 1 行
struct EraRow {
    /// 0（明治）〜 4（令和）
    let index: Int
    /// 明治
    let name: String
    /// M
    let abbr: Unicode.Scalar
    /// 明
    let one: Unicode.Scalar
    /// 初日（通日）
    let start: Int
    /// 末日（通日）。令和は nil
    let end: Int?
}

enum DatesCore {
    /// 一覧の要素・営業日を探す日数の上限
    static let listLimit = 3700
    /// 祝日の範囲（年）
    static let holMin = 1955
    static let holMax = 2099
    /// 和暦の範囲（年）
    static let warekiMinYear = 1873
    static let warekiMaxYear = 2099

    static let minOrd = 1
    /// 9999-12-31
    static let maxOrd = 3652059
    private static let cum = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]

    // ---- エラー
    static func rangeError(_ message: String = "日付が範囲外です", errorCode: String? = DatesErrorCodes.dateOutOfRange) -> HikariKitDateError {
        HikariKitDateError(.range, message, errorCode: errorCode)
    }

    static func invalid(_ message: String = "不正な値です", errorCode: String? = nil) -> HikariKitDateError {
        HikariKitDateError(.invalid, message, errorCode: errorCode)
    }

    static func parseError(_ message: String = "読み取れません", errorCode: String? = nil) -> HikariKitDateError {
        HikariKitDateError(.parse, message, errorCode: errorCode)
    }

    // ---- 整数の割り算（切り下げ・割る数が正のときの余り）
    static func fdiv(_ a: Int, _ b: Int) -> Int {
        let q = a / b
        return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q
    }

    static func fmod(_ a: Int, _ b: Int) -> Int {
        let r = a % b
        return r < 0 ? r + b : r
    }

    /// 0 の方へ切り捨てる整数の割り算
    static func tdiv(_ a: Int, _ b: Int) -> Int { a / b }

    // ---- 暦
    static func isLeap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }

    static func dim(_ y: Int, _ m: Int) -> Int {
        if m == 2 { return isLeap(y) ? 29 : 28 }
        return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31
    }

    /// 年月日 → 通日（0001-01-01 = 1）
    static func toOrd(_ y: Int, _ m: Int, _ d: Int) -> Int {
        let y1 = y - 1
        return y1 * 365 + fdiv(y1, 4) - fdiv(y1, 100) + fdiv(y1, 400) + cum[m - 1] + (m > 2 && isLeap(y) ? 1 : 0) + d
    }

    /// 通日 → (年, 月, 日)
    static func fromOrd(_ n: Int) -> (Int, Int, Int) {
        let n0 = n - 1
        let q400 = fdiv(n0, 146097)
        var r = n0 - q400 * 146097
        let q100 = min(r / 36524, 3)
        r -= q100 * 36524
        let q4 = r / 1461
        r -= q4 * 1461
        let q1 = min(r / 365, 3)
        r -= q1 * 365
        let y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1
        var m = 1
        while r >= dim(y, m) {
            r -= dim(y, m)
            m += 1
        }
        return (y, m, r + 1)
    }

    /// ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜
    static func isoWd(_ n: Int) -> Int { fmod(n - 1, 7) + 1 }

    /// 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE）
    @discardableResult
    static func chk(_ n: Int) throws -> Int {
        if n < minOrd || n > maxOrd { throw rangeError() }
        return n
    }

    /// CalendarDate → 通日（西暦 1〜9999 年の外は RANGE）
    static func ordOf(_ d: CalendarDate) throws -> Int {
        if d.year < 1 || d.year > 9999 { throw rangeError() }
        return toOrd(d.year, d.month, d.day)
    }

    /// 通日 → CalendarDate（範囲外は RANGE）
    static func dateOf(_ n: Int) throws -> CalendarDate {
        try chk(n)
        let (y, m, d) = fromOrd(n)
        return CalendarDate(unchecked: y, m, d)
    }

    // ---- 文字
    /// 0 埋め
    static func zpad(_ v: Int, _ width: Int) -> String {
        let s = String(v < 0 ? -v : v)
        let z = s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
        return v < 0 ? "-" + z : z
    }

    static func fmtDate(_ n: Int) -> String {
        let (y, m, d) = fromOrd(n)
        return zpad(y, 4) + "-" + zpad(m, 2) + "-" + zpad(d, 2)
    }

    static func fmtYm(_ y: Int, _ m: Int) -> String { zpad(y, 4) + "-" + zpad(m, 2) }

    /// 半角の数字だけの並びか（空は false）
    static func isdig(_ s: ArraySlice<Unicode.Scalar>) -> Bool {
        !s.isEmpty && s.allSatisfy { $0.value >= 0x30 && $0.value <= 0x39 }
    }

    /// 半角の数字の並びの値（呼び出し側が isdig を確かめてから。9 桁を超えない前提）
    static func digVal(_ s: ArraySlice<Unicode.Scalar>) -> Int {
        var v = 0
        for c in s { v = v * 10 + Int(c.value - 0x30) }
        return v
    }

    /// `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。
    static func parseIso(_ s: [Unicode.Scalar]) throws -> Int {
        if s.count != 10 || s[4] != "-" || s[7] != "-" || !isdig(s[0..<4]) || !isdig(s[5..<7]) || !isdig(s[8..<10]) {
            throw invalid("YYYY-MM-DD の形ではありません", errorCode: DatesCalcErrorCodes.dateFormat)
        }
        let y = digVal(s[0..<4]), m = digVal(s[5..<7]), d = digVal(s[8..<10])
        if y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m) {
            throw invalid("存在しない日付です", errorCode: ComErrorCodes.noSuchDate)
        }
        return toOrd(y, m, d)
    }

    static func parseIso(_ s: String) throws -> Int { try parseIso(Array(s.unicodeScalars)) }

    /// `YYYY-MM` → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。
    static func parseYm(_ s: [Unicode.Scalar]) throws -> (Int, Int) {
        if s.count != 7 || s[4] != "-" || !isdig(s[0..<4]) || !isdig(s[5..<7]) {
            throw invalid("YYYY-MM の形ではありません", errorCode: DatesCalcErrorCodes.yearMonthFormat)
        }
        let y = digVal(s[0..<4]), m = digVal(s[5..<7])
        if m < 1 || m > 12 { throw invalid("月は 1〜12 です", errorCode: DatesCalcErrorCodes.badMonth) }
        if y < 1 { throw rangeError() }
        return (y, m)
    }

    static func parseYm(_ s: String) throws -> (Int, Int) { try parseYm(Array(s.unicodeScalars)) }

    /// あふれたら RANGE にする足し算
    static func add(_ a: Int, _ b: Int) throws -> Int {
        let (r, ov) = a.addingReportingOverflow(b)
        if ov { throw rangeError() }
        return r
    }

    /// あふれたら RANGE にする掛け算
    static func mul(_ a: Int, _ b: Int) throws -> Int {
        let (r, ov) = a.multipliedReportingOverflow(by: b)
        if ov { throw rangeError() }
        return r
    }

    static func ymAdd(_ y: Int, _ m: Int, _ k: Int) throws -> (Int, Int) {
        let t = try add(y * 12 + (m - 1), k)
        let y2 = fdiv(t, 12), m2 = fmod(t, 12) + 1
        if y2 < 1 || y2 > 9999 { throw rangeError() }
        return (y2, m2)
    }

    static func needYear(_ y: Int) throws {
        if y < 1 || y > 9999 { throw rangeError("年は 1〜9999 です", errorCode: DatesErrorCodes.yearOutOfRange) }
    }

    static func needMonth(_ m: Int) throws {
        if m < 1 || m > 12 { throw invalid("月は 1〜12 です", errorCode: DatesCalcErrorCodes.badMonth) }
    }

    // ---- 曜日の名前
    static let wdKanji: [Unicode.Scalar] = ["月", "火", "水", "木", "金", "土", "日"]
    static let wdEn3 = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    static let wdEn = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

    // ---- 元号
    static let eras: [EraRow] = [
        EraRow(index: 0, name: "明治", abbr: "M", one: "明", start: toOrd(1868, 1, 25), end: toOrd(1912, 7, 29)),
        EraRow(index: 1, name: "大正", abbr: "T", one: "大", start: toOrd(1912, 7, 30), end: toOrd(1926, 12, 24)),
        EraRow(index: 2, name: "昭和", abbr: "S", one: "昭", start: toOrd(1926, 12, 25), end: toOrd(1989, 1, 7)),
        EraRow(index: 3, name: "平成", abbr: "H", one: "平", start: toOrd(1989, 1, 8), end: toOrd(2019, 4, 30)),
        EraRow(index: 4, name: "令和", abbr: "R", one: "令", start: toOrd(2019, 5, 1), end: nil),
    ]
    static let warekiMinOrd = toOrd(warekiMinYear, 1, 1)
    static let warekiMaxOrd = toOrd(warekiMaxYear, 12, 31)

    /// 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE）
    static func eraOfOrd(_ n: Int) throws -> EraRow {
        if n < warekiMinOrd || n > warekiMaxOrd {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", errorCode: DatesErrorCodes.warekiOutOfRange)
        }
        for e in eras.reversed() where n >= e.start { return e }
        throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", errorCode: DatesErrorCodes.warekiOutOfRange)   // 元号の表の更新に備えた守り
    }

    /// (元号の行, 元号の年)
    static func eraParts(_ n: Int) throws -> (EraRow, Int) {
        let e = try eraOfOrd(n)
        return (e, fromOrd(n).0 - fromOrd(e.start).0 + 1)
    }

    // ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
    /// 祝日の名前。祝日でなければ nil。1955〜2099 年の外は RANGE。
    static func holidayName(_ n: Int) throws -> String? {
        let (y, m, d) = fromOrd(n)
        if y < holMin || y > holMax { throw rangeError("祝日は 1955〜2099 年だけです", errorCode: DatesErrorCodes.holidayYearOutOfRange) }
        return try Holidays.nameOf(CalendarDate(unchecked: y, m, d))
    }
}
