/// 会社のカレンダー：文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／営業時間で期限を求める。
///
/// 定義の書き方・誤りの場所つきの INVALID（`HikariKitCalendarError.location`）は `docs/dates-ext.md`。
/// 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
/// 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
/// 関数 id は `dates.calendar.*`。最後の引数 `calendar` が定義の文字列。
public enum CompanyCalendar {

    // ---- adjust の寄せ方（既存の日付モジュールの寄せ方と同じ番号）
    public static let adjustNone = 0
    public static let adjustNext = 1
    public static let adjustPrev = 2
    /// 翌営業日（月をまたぐなら前営業日）
    public static let adjustNextOrPrev = 3
    /// 前営業日（月をまたぐなら翌営業日）
    public static let adjustPrevOrNext = 4

    typealias S = [Unicode.Scalar]

    private static let calWd = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
    private static let calNames = ["base", "weekly", "nth", "yearly", "holiday", "dates", "work"]
    private static let calBases = ["none", "std", "bank", "gov"]
    private static let nthHeads = ["1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"]

    struct MD: Comparable, Hashable {
        let m: Int
        let d: Int
        static func < (a: MD, b: MD) -> Bool { a.m != b.m ? a.m < b.m : a.d < b.d }
    }

    struct Range2: Comparable, Hashable {
        let a: Int
        let b: Int
        static func < (x: Range2, y: Range2) -> Bool { x.a != y.a ? x.a < y.a : x.b < y.b }
    }

    struct YRange: Comparable, Hashable {
        let a: MD
        let b: MD
        static func < (x: YRange, y: YRange) -> Bool { x.a != y.a ? x.a < y.a : x.b < y.b }
    }

    /// 読み込んだカレンダーの定義
    /// 他のモジュール（dates_terms など）が使う内部の部品でもある（公開 API ではない）
    struct Cal {
        var base = "none"
        var weekly: [Int] = []                 // ISO の曜日（昇順）
        var nth: [(Int, Int)] = []             // (n, 曜日)（曜日・n の昇順）
        var yearly: [YRange] = []
        var holiday = "none"
        var dates: [Range2] = []
        var work: [Range2] = []
        var text = ""
        var usesHoliday = false
    }

    // ---------------------------------------------------------------- 定義の読み取り
    private static func isWs(_ c: Unicode.Scalar) -> Bool {
        c == " " || c == "\t" || c == "\r" || c == "\n" || c == "　"
    }

    private static func str(_ s: S) -> String {
        var r = String.UnicodeScalarView()
        r.append(contentsOf: s)
        return String(r)
    }

    /// 区切りで分ける（空の要素も残す。Python の split と同じ）
    private static func split(_ s: S, _ sep: Unicode.Scalar) -> [S] {
        var out: [S] = []
        var cur: S = []
        for c in s {
            if c == sep {
                out.append(cur)
                cur = []
            } else {
                cur.append(c)
            }
        }
        out.append(cur)
        return out
    }

    /// 2 文字の区切り `..` で分ける
    private static func splitDots(_ s: S) -> [S] {
        var out: [S] = []
        var cur: S = []
        var i = 0
        while i < s.count {
            if s[i] == "." && i + 1 < s.count && s[i + 1] == "." {
                out.append(cur)
                cur = []
                i += 2
            } else {
                cur.append(s[i])
                i += 1
            }
        }
        out.append(cur)
        return out
    }

    private static func items(_ value: S) -> [S] {
        value.isEmpty ? [] : split(value, ",")
    }

    private static func parseMd(_ t: S, _ name: String, _ idx: Int) throws -> MD {
        if t.count != 5 || t[2] != "-" || !DatesCore.isdig(t[0..<2]) || !DatesCore.isdig(t[3..<5]) {
            throw HikariKitCalendarError.invalidAt("\(name):\(idx)", errorCode: DatesCalendarErrorCodes.badYearlyItem)
        }
        let m = DatesCore.digVal(t[0..<2]), d = DatesCore.digVal(t[3..<5])
        if m < 1 || m > 12 || d < 1 || d > DatesCore.dim(2000, m) {      // 2/29 は書いてよい（うるう年だけ休み）
            throw HikariKitCalendarError.invalidAt("\(name):\(idx)", errorCode: DatesCalendarErrorCodes.badYearlyItem)
        }
        return MD(m: m, d: d)
    }

    private static func parseDateItem(_ t: S, _ name: String, _ idx: Int) throws -> Range2 {
        let parts = splitDots(t)
        if parts.count > 2 { throw HikariKitCalendarError.invalidAt("\(name):\(idx)", errorCode: DatesCalendarErrorCodes.badDateItem) }
        let a: Int, b: Int
        do {
            a = try DatesCore.parseIso(parts[0])
            b = parts.count == 1 ? a : try DatesCore.parseIso(parts[1])
        } catch {
            throw HikariKitCalendarError.invalidAt("\(name):\(idx)", errorCode: DatesCalendarErrorCodes.badDateItem)
        }
        if a > b { throw HikariKitCalendarError.invalidAt("\(name):\(idx)", errorCode: DatesCalendarErrorCodes.badDateItem) }
        return Range2(a: a, b: b)
    }

    private static func fmtMd(_ t: MD) -> String { DatesCore.zpad(t.m, 2) + "-" + DatesCore.zpad(t.d, 2) }

    private static func fmtRanges(_ v: [Range2]) -> String {
        v.map { $0.a == $0.b ? DatesCore.fmtDate($0.a) : DatesCore.fmtDate($0.a) + ".." + DatesCore.fmtDate($0.b) }
            .joined(separator: ",")
    }

    /// カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
    /// 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
    static func parseCalendar(_ text: String) throws -> Cal {
        var cal = Cal()
        let s: S = text.unicodeScalars.filter { !isWs($0) }
        var seen = Set<String>()
        for seg in split(s, ";") {
            if seg.isEmpty { continue }
            let eq = seg.firstIndex(of: "=")
            let name = str(eq == nil ? seg : Array(seg[0..<eq!]))
            let value: S = eq == nil ? [] : Array(seg[(eq! + 1)...])
            if !calNames.contains(name) { throw HikariKitCalendarError.invalidAt(name, errorCode: DatesCalendarErrorCodes.unknownOrDuplicateName) }
            if seen.contains(name) { throw HikariKitCalendarError.invalidAt(name, errorCode: DatesCalendarErrorCodes.unknownOrDuplicateName) }
            seen.insert(name)
            if eq == nil { throw HikariKitCalendarError.invalidAt(name, errorCode: DatesCalendarErrorCodes.missingEquals) }
            let v = str(value)
            switch name {
            case "base":
                if !calBases.contains(v) { throw HikariKitCalendarError.invalidAt(name, errorCode: DatesCalendarErrorCodes.badBaseOrHoliday) }
                cal.base = v
            case "holiday":
                if v != "jp" && v != "none" { throw HikariKitCalendarError.invalidAt(name, errorCode: DatesCalendarErrorCodes.badBaseOrHoliday) }
                cal.holiday = v
            case "weekly":
                var got = Set<Int>()
                for (k, t) in items(value).enumerated() {
                    guard let w = calWd.firstIndex(of: str(t)) else { throw HikariKitCalendarError.invalidAt("weekly:\(k + 1)", errorCode: DatesCalendarErrorCodes.badWeeklyOrNth) }
                    got.insert(w + 1)
                }
                cal.weekly = got.sorted()
            case "nth":
                var got = Set<Range2>()      // a = 曜日, b = n（曜日・n の順に並べるため）
                for (k, t) in items(value).enumerated() {
                    let w = t.count >= 3 ? str(Array(t[(t.count - 3)...])) : str(t)
                    let head = t.count >= 3 ? str(Array(t[0..<(t.count - 3)])) : ""
                    guard let wi = calWd.firstIndex(of: w), nthHeads.contains(head) else {
                        throw HikariKitCalendarError.invalidAt("nth:\(k + 1)", errorCode: DatesCalendarErrorCodes.badWeeklyOrNth)
                    }
                    got.insert(Range2(a: wi + 1, b: Int(head)!))
                }
                cal.nth = got.sorted().map { ($0.b, $0.a) }
            case "yearly":
                var got = Set<YRange>()
                for (k, t) in items(value).enumerated() {
                    let parts = splitDots(t)
                    if parts.count > 2 { throw HikariKitCalendarError.invalidAt("yearly:\(k + 1)", errorCode: DatesCalendarErrorCodes.badYearlyItem) }
                    let a = try parseMd(parts[0], "yearly", k + 1)
                    let b = parts.count == 1 ? a : try parseMd(parts[1], "yearly", k + 1)
                    got.insert(YRange(a: a, b: b))
                }
                cal.yearly = got.sorted()
            default:                                  // dates / work
                var got = Set<Range2>()
                for (k, t) in items(value).enumerated() {
                    got.insert(try parseDateItem(t, name, k + 1))
                }
                if name == "dates" { cal.dates = got.sorted() } else { cal.work = got.sorted() }
            }
        }
        cal.usesHoliday = cal.base != "none" || cal.holiday == "jp"
        // 決まった形
        var parts: [String] = []
        if seen.contains("base") { parts.append("base=" + cal.base) }
        if !cal.weekly.isEmpty { parts.append("weekly=" + cal.weekly.map { calWd[$0 - 1] }.joined(separator: ",")) }
        if !cal.nth.isEmpty { parts.append("nth=" + cal.nth.map { "\($0.0)\(calWd[$0.1 - 1])" }.joined(separator: ",")) }
        if !cal.yearly.isEmpty {
            parts.append("yearly=" + cal.yearly.map { $0.a == $0.b ? fmtMd($0.a) : fmtMd($0.a) + ".." + fmtMd($0.b) }
                .joined(separator: ","))
        }
        if seen.contains("holiday") { parts.append("holiday=" + cal.holiday) }
        if !cal.dates.isEmpty { parts.append("dates=" + fmtRanges(cal.dates)) }
        if !cal.work.isEmpty { parts.append("work=" + fmtRanges(cal.work)) }
        cal.text = parts.joined(separator: ";")
        return cal
    }

    // ---------------------------------------------------------------- 休みの判定
    private static func inRanges(_ n: Int, _ rs: [Range2]) -> Bool {
        for r in rs where r.a <= n && n <= r.b { return true }
        return false
    }

    private static func closedReason(_ cal: Cal, _ n: Int) throws -> String? {
        if inRanges(n, cal.work) { return nil }                 // 決め: work に当たれば祝日の範囲も見ずに営業日
        let (y, m, d) = DatesCore.fromOrd(n)
        if cal.usesHoliday && (y < DatesCore.holMin || y > DatesCore.holMax) { throw DatesCore.rangeError(errorCode: DatesErrorCodes.holidayYearOutOfRange) }
        let w = DatesCore.isoWd(n)
        if cal.base != "none" {
            if w == 6 { return "土曜" }
            if w == 7 { return "日曜" }
        }
        if cal.usesHoliday, let h = try DatesCore.holidayName(n) { return h }
        if cal.base == "bank" && ((m == 12 && d == 31) || (m == 1 && d <= 3)) { return "年末年始" }
        if cal.base == "gov" && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) { return "年末年始" }
        if cal.weekly.contains(w) { return "毎週" }
        if !cal.nth.isEmpty {
            let k = (d - 1) / 7 + 1
            let back = (DatesCore.dim(y, m) - d) / 7 + 1
            for (nn, ww) in cal.nth where ww == w && (k == nn || back == -nn) {
                let k1 = String(DatesCore.wdKanji[w - 1])
                if nn > 0 { return "第\(nn)\(k1)曜" }
                if nn == -1 { return "最終\(k1)曜" }
                return "後ろから第\(-nn)\(k1)曜"
            }
        }
        let md = MD(m: m, d: d)
        for r in cal.yearly {
            if r.a <= r.b ? (r.a <= md && md <= r.b) : (md >= r.a || md <= r.b) { return "毎年" }
        }
        if inRanges(n, cal.dates) { return "指定日" }
        return nil
    }

    static func isBd(_ cal: Cal, _ n: Int) throws -> Bool {
        try closedReason(cal, n) == nil
    }

    /// n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE
    static func step(_ cal: Cal, _ n: Int, _ direction: Int) throws -> Int {
        var c = n
        for _ in 0..<DatesCore.listLimit {
            c += direction
            if c < DatesCore.minOrd || c > DatesCore.maxOrd { throw DatesCore.rangeError() }
            if try isBd(cal, c) { return c }
        }
        throw DatesCore.rangeError(errorCode: DatesCalendarErrorCodes.noBusinessDayInLimit)
    }

    static func monthRange(_ y: Int, _ m: Int) throws -> (Int, Int) {
        try DatesCore.needMonth(m)
        try DatesCore.needYear(y)
        let first = DatesCore.toOrd(y, m, 1)
        return (first, first + DatesCore.dim(y, m) - 1)
    }

    static func nthBd(_ cal: Cal, _ y: Int, _ m: Int, _ k: Int) throws -> Int {
        if k == 0 { throw HikariKitCalendarError.invalidAt(errorCode: DatesErrorCodes.badNthOrMonth) }
        let (first, last) = try monthRange(y, m)
        var c = 0
        var n = k > 0 ? first : last
        let stepBy = k > 0 ? 1 : -1
        let want = k > 0 ? k : -k
        while n >= first && n <= last {
            if try isBd(cal, n) {
                c += 1
                if c == want { return n }
            }
            n += stepBy
        }
        throw HikariKitCalendarError.invalidAt(errorCode: DatesErrorCodes.notEnoughBusinessDays)
    }

    // ---------------------------------------------------------------- 営業時間
    /// 営業時間の定義 `09:00-12:00,13:00-18:00` → [(開始の分, 終了の分)]。誤りは INVALID。
    /// 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
    static func parseHours(_ text: String) throws -> [(Int, Int)] {
        let t = Array(text.unicodeScalars)
        if t.isEmpty { throw HikariKitCalendarError.invalidAt(errorCode: DatesCalendarErrorCodes.badHours) }
        var out: [(Int, Int)] = []
        for part in split(t, ",") {
            if part.count != 11 || part[5] != "-" { throw HikariKitCalendarError.invalidAt(errorCode: DatesCalendarErrorCodes.badHours) }
            let a = try hm(Array(part[0..<5]), false, DatesCalendarErrorCodes.badHours), b = try hm(Array(part[6...]), true, DatesCalendarErrorCodes.badHours)
            if a >= b || (!out.isEmpty && a < out[out.count - 1].1) { throw HikariKitCalendarError.invalidAt(errorCode: DatesCalendarErrorCodes.badHours) }
            out.append((a, b))
        }
        return out
    }

    static func hm(_ t: S, _ allow24: Bool, _ code: String) throws -> Int {
        if t.count != 5 || t[2] != ":" || !DatesCore.isdig(t[0..<2]) || !DatesCore.isdig(t[3..<5]) {
            throw HikariKitCalendarError.invalidAt(errorCode: code)
        }
        let h = DatesCore.digVal(t[0..<2]), mi = DatesCore.digVal(t[3..<5])
        if mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24)) { throw HikariKitCalendarError.invalidAt(errorCode: code) }
        return h * 60 + mi
    }

    /// `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID
    static func parseDt(_ text: String) throws -> (Int, Int) {
        let s = Array(text.unicodeScalars)
        if s.count != 16 || s[10] != " " { throw HikariKitCalendarError.invalidAt(errorCode: DatesCalendarErrorCodes.badDatetime) }
        let n = try DatesCore.parseIso(Array(s[0..<10]))
        return (n, try hm(Array(s[11...]), false, DatesCalendarErrorCodes.badDatetime))
    }

    static func fmtDt(_ n0: Int, _ hm0: Int) throws -> String {
        var n = n0, h = hm0
        if h >= 1440 {
            n += 1
            h -= 1440
            try DatesCore.chk(n)
        }
        return DatesCore.fmtDate(n) + " " + DatesCore.zpad(h / 60, 2) + ":" + DatesCore.zpad(h % 60, 2)
    }

    // ---------------------------------------------------------------- 公開
    /// 定義を検査して決まった形に並べ直す。誤りは `HikariKitCalendarError`（location に場所）。
    public static func normalize(_ calendar: String) throws -> String { do {
        return try parseCalendar(calendar).text
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_NORMALIZE, [calendar])
        }
    }

    /// 営業日か
    public static func isBusinessDay(_ date: DatesDate, _ calendar: String) throws -> Bool { do {
        return try isBd(try parseCalendar(calendar), try DatesCore.ordOf(date))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_IS_BUSINESS_DAY, [date, calendar])
        }
    }

    /// 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら nil。
    public static func closedReason(_ date: DatesDate, _ calendar: String) throws -> String? { do {
        return try closedReason(try parseCalendar(calendar), try DatesCore.ordOf(date))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_CLOSED_REASON, [date, calendar])
        }
    }

    /// 翌営業日
    public static func nextBusinessDay(_ date: DatesDate, _ calendar: String) throws -> DatesDate { do {
        return try DatesCore.dateOf(try step(try parseCalendar(calendar), try DatesCore.ordOf(date), 1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_NEXT_BUSINESS_DAY, [date, calendar])
        }
    }

    /// 前営業日
    public static func prevBusinessDay(_ date: DatesDate, _ calendar: String) throws -> DatesDate { do {
        return try DatesCore.dateOf(try step(try parseCalendar(calendar), try DatesCore.ordOf(date), -1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_PREV_BUSINESS_DAY, [date, calendar])
        }
    }

    /// n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。
    public static func addBusinessDays(_ date: DatesDate, _ n: Int, _ calendar: String) throws -> DatesDate { do {
        var cur = try DatesCore.ordOf(date)
        let cal = try parseCalendar(calendar)
        let s = n >= 0 ? 1 : -1
        var left = n.magnitude
        while left > 0 {
            cur = try step(cal, cur, s)
            left -= 1
        }
        return try DatesCore.dateOf(cur)
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_DAYS, [date, n, calendar])
        }
    }

    /// 休みの日を営業日に寄せる（mode は 0〜4。`adjustNone` ほか）。
    public static func adjust(_ date: DatesDate, _ mode: Int, _ calendar: String) throws -> DatesDate { do {
        let n = try DatesCore.ordOf(date)
        if mode < 0 || mode > 4 { throw HikariKitCalendarError.invalidAt(errorCode: ComErrorCodes.badEnum) }        // 列挙の番号の誤りは、定義の誤りより先
        let cal = try parseCalendar(calendar)
        if mode == 0 { return date }
        if try isBd(cal, n) { return date }
        if mode == 1 { return try DatesCore.dateOf(try step(cal, n, 1)) }
        if mode == 2 { return try DatesCore.dateOf(try step(cal, n, -1)) }
        let (y0, m0, _) = DatesCore.fromOrd(n)
        if mode == 3 {
            let f = try step(cal, n, 1)
            let (fy, fm, _) = DatesCore.fromOrd(f)
            return try DatesCore.dateOf((fy == y0 && fm == m0) ? f : try step(cal, n, -1))
        }
        let p = try step(cal, n, -1)
        let (py, pm, _) = DatesCore.fromOrd(p)
        return try DatesCore.dateOf((py == y0 && pm == m0) ? p : try step(cal, n, 1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_ADJUST, [date, mode, calendar])
        }
    }

    /// 両端を含む営業日数。from が後なら負。
    public static func countBusinessDays(_ from: DatesDate, _ to: DatesDate, _ calendar: String) throws -> Int { do {
        var a = try DatesCore.ordOf(from), b = try DatesCore.ordOf(to)
        let cal = try parseCalendar(calendar)
        var sign = 1
        if a > b {
            swap(&a, &b)
            sign = -1
        }
        var c = 0
        var n = a
        while n <= b {
            if try isBd(cal, n) { c += 1 }
            n += 1
        }
        return c * sign
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_COUNT_BUSINESS_DAYS, [from, to, calendar])
        }
    }

    /// 期間の営業日の一覧（3,700 個を超えると RANGE）。
    public static func listBusinessDays(_ from: DatesDate, _ to: DatesDate, _ calendar: String) throws -> [DatesDate] { do {
        let a = try DatesCore.ordOf(from), b = try DatesCore.ordOf(to)
        let cal = try parseCalendar(calendar)
        var out: [DatesDate] = []
        var n = a
        while n <= b {
            if try isBd(cal, n) {
                out.append(try DatesCore.dateOf(n))
                if out.count > DatesCore.listLimit { throw DatesCore.rangeError(errorCode: DatesCalcErrorCodes.listTooLong) }
            }
            n += 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_BUSINESS_DAYS, [from, to, calendar])
        }
    }

    /// 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。
    public static func listClosedDays(_ from: DatesDate, _ to: DatesDate, _ calendar: String) throws -> [[String]] { do {
        let a = try DatesCore.ordOf(from), b = try DatesCore.ordOf(to)
        let cal = try parseCalendar(calendar)
        var out: [[String]] = []
        var n = a
        while n <= b {
            if let r = try closedReason(cal, n) {
                out.append([DatesCore.fmtDate(n), r])
                if out.count > DatesCore.listLimit { throw DatesCore.rangeError(errorCode: DatesCalcErrorCodes.listTooLong) }
            }
            n += 1
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_CLOSED_DAYS, [from, to, calendar])
        }
    }

    /// 月の営業日数
    public static func businessDaysInMonth(year: Int, month: Int, _ calendar: String) throws -> Int { do {
        let cal = try parseCalendar(calendar)
        let (first, last) = try monthRange(year, month)
        var c = 0
        for n in first...last {
            if try isBd(cal, n) { c += 1 }
        }
        return c
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, [year, month, calendar])
        }
    }

    /// 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。
    public static func nthBusinessDay(year: Int, month: Int, n: Int, _ calendar: String) throws -> DatesDate { do {
        return try DatesCore.dateOf(try nthBd(try parseCalendar(calendar), year, month, n))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_NTH_BUSINESS_DAY, [year, month, n, calendar])
        }
    }

    /// 月の最終営業日
    public static func lastBusinessDay(year: Int, month: Int, _ calendar: String) throws -> DatesDate { do {
        return try DatesCore.dateOf(try nthBd(try parseCalendar(calendar), year, month, -1))
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_LAST_BUSINESS_DAY, [year, month, calendar])
        }
    }

    /// 営業時間だけを数えて minutes 分後の日時（`YYYY-MM-DD HH:MM`）。hours は `09:00-12:00,13:00-18:00` の形。
    public static func addBusinessMinutes(_ datetime: String, _ minutes: Int, _ hours: String, _ calendar: String) throws -> String { do {
        let (n, t0) = try parseDt(datetime)
        if minutes < 0 { throw HikariKitCalendarError.invalidAt(errorCode: DatesCalendarErrorCodes.negativeMinutes) }
        let periods = try parseHours(hours)
        let cal = try parseCalendar(calendar)
        var day = n
        var t = t0
        if !(try isBd(cal, day)) {
            day = try step(cal, day, 1)
            t = 0
        }
        var remaining = minutes
        var at = 0
        search: while true {
            for (s, e) in periods {
                if e <= t { continue }                   // もう終わった時間帯
                let start = max(s, t)
                if remaining <= e - start { at = start + remaining; break search }
                remaining -= e - start
            }
            day = try step(cal, day, 1)
            t = 0
        }
        return try fmtDt(day, at)
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_MINUTES, [datetime, minutes, hours, calendar])
        }
    }

    /// 2 つの日時の間の営業時間（分）。from が後なら負。
    public static func businessMinutesBetween(_ fromDatetime: String, _ toDatetime: String, _ hours: String, _ calendar: String) throws -> Int { do {
        var a = try parseDt(fromDatetime)
        var b = try parseDt(toDatetime)
        let periods = try parseHours(hours)
        let cal = try parseCalendar(calendar)
        var sign = 1
        if a.0 > b.0 || (a.0 == b.0 && a.1 > b.1) {
            swap(&a, &b)
            sign = -1
        }
        var total = 0
        var n = a.0
        while n <= b.0 {
            if try isBd(cal, n) {
                let lo = n == a.0 ? a.1 : 0
                let hi = n == b.0 ? b.1 : 1440
                for (s, e) in periods { total += max(0, min(e, hi) - max(s, lo)) }
            }
            n += 1
        }
        return total * sign
        } catch let lookError {
            throw lookAt(lookError, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, [fromDatetime, toDatetime, hours, calendar])
        }
    }
}
