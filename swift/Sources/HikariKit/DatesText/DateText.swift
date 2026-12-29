/// 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
///
/// 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
/// 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は `docs/dates-ext.md`。
/// 関数 id は `dates.text.*`。文字は Unicode スカラー単位で扱い、Unicode の正規化（NFKC）は使わない。
public enum DateText {

    // ---- format_range の書式
    /// 2026年4月1日〜2027年3月31日
    public static let rangeSeireki = 0
    /// 2026年4月1日〜30日（同じ年・月を省く）
    public static let rangeSeirekiShort = 1
    /// 令和8年4月1日〜令和9年3月31日
    public static let rangeWareki = 2
    /// 令和8年4月1日〜30日
    public static let rangeWarekiShort = 3
    // ---- format_year_month の書式
    /// 2026年12月
    public static let ymSeireki = 0
    /// 令和8年12月
    public static let ymWareki = 1
    /// R8.12
    public static let ymAbbr = 2
    /// R08.12
    public static let ymAbbrZero = 3

    private typealias S = [Unicode.Scalar]

    private static let kPos: [Unicode.Scalar] = ["〇", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
    private static let kUnits: [Unicode.Scalar] = ["十", "百", "千"]
    private static let kDigits19: [Unicode.Scalar] = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]

    // ---------------------------------------------------------------- 文字の補助
    private static func isWs(_ c: Unicode.Scalar) -> Bool {
        c == " " || c == "\t" || c == "\r" || c == "\n" || c == "　"
    }

    private static func isDigit(_ c: Unicode.Scalar) -> Bool { c.value >= 0x30 && c.value <= 0x39 }

    private static func isKanjiNum(_ c: Unicode.Scalar) -> Bool {
        kPos.contains(c) || kUnits.contains(c)
    }

    private static func str(_ s: S) -> String {
        var r = String.UnicodeScalarView()
        r.append(contentsOf: s)
        return String(r)
    }

    private static func str(_ s: ArraySlice<Unicode.Scalar>) -> String { str(Array(s)) }

    private static func startsWith(_ s: S, _ p: S, at i: Int) -> Bool {
        if i < 0 || i + p.count > s.count { return false }
        for k in 0..<p.count where s[i + k] != p[k] { return false }
        return true
    }

    private static func lowerAscii(_ s: S) -> S {
        s.map { ($0.value >= 65 && $0.value <= 90) ? Unicode.Scalar($0.value + 32)! : $0 }
    }

    /// 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。
    private static func norm(_ text: String) -> S {
        text.unicodeScalars.map { c in
            (c.value >= 0xFF01 && c.value <= 0xFF5E) ? Unicode.Scalar(c.value - 0xFEE0)! : c
        }
    }

    private static func stripWs(_ s: S) -> S {
        var i = 0, j = s.count
        while i < j && isWs(s[i]) { i += 1 }
        while j > i && isWs(s[j - 1]) { j -= 1 }
        return Array(s[i..<j])
    }

    /// 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば nil
    private static func weekdayToken(_ tok: S) -> Int? {
        let wk = DatesCore.wdKanji
        if tok.count == 1, let i = wk.firstIndex(of: tok[0]) { return i + 1 }
        if tok.count == 3, let i = wk.firstIndex(of: tok[0]), tok[1] == "曜", tok[2] == "日" { return i + 1 }
        let low = lowerAscii(tok)
        for i in 0..<7 {
            if low == lowerAscii(Array(DatesCore.wdEn3[i].unicodeScalars)) || low == lowerAscii(Array(DatesCore.wdEn[i].unicodeScalars)) {
                return i + 1
            }
        }
        return nil
    }

    /// 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。
    private static func squeezeWs(_ s: S) throws -> S {
        var out: S = []
        for i in 0..<s.count {
            let c = s[i]
            if isWs(c) {
                if i > 0 && i < s.count - 1 {
                    let a = s[i - 1]
                    var j = i + 1
                    while j < s.count && isWs(s[j]) { j += 1 }
                    let bNum = j >= s.count ? true : (isDigit(s[j]) || isKanjiNum(s[j]))
                    if (isDigit(a) || isKanjiNum(a)) && bNum { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
                }
                continue
            }
            out.append(c)
        }
        return out
    }

    /// 末尾の曜日を取り除く。(残り, ISO の曜日 or nil)。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
    /// かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
    private static func stripWeekday(_ s: S) -> (S, Int?) {
        if s.last == ")", let i = s.lastIndex(of: "(") {
            if let w = weekdayToken(Array(s[(i + 1)..<(s.count - 1)])) {
                return (stripWs(Array(s[0..<i])), w)
            }
        }
        if s.count >= 3 && s[s.count - 2] == "曜" && s[s.count - 1] == "日", let k = DatesCore.wdKanji.firstIndex(of: s[s.count - 3]) {
            return (stripWs(Array(s[0..<(s.count - 3)])), k + 1)
        }
        return (s, nil)
    }

    // ---------------------------------------------------------------- 数の読み取り
    /// 数の形。digits は半角の桁数、pos は 〇 の並べ書き（文字数）、place は位取り（千があるか）
    private enum Form {
        case digits(Int)
        case pos(Int)
        case place(Bool)
    }

    private struct Num {
        let arabic: Bool
        let value: Int
        let form: Form
        let next: Int
    }

    /// 値が大きくなりすぎないための上限（これ以上は、どの検査でも範囲外になる）
    private static let valueCap = 1_000_000_000_000

    /// 漢数字の並びの値と形。読めなければ nil。位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
    private static func kanjiValue(_ tok: S) -> (Int, Form)? {
        if tok.allSatisfy({ kPos.contains($0) }) {
            var v = 0
            for c in tok { v = min(v * 10 + kPos.firstIndex(of: c)!, valueCap) }
            return (v, .pos(tok.count))
        }
        var pos = 0, total = 0, hasSen = false
        let units: [(Unicode.Scalar, Int)] = [("千", 1000), ("百", 100), ("十", 10)]
        for (unit, mult) in units {
            if pos + 1 < tok.count && kDigits19.contains(tok[pos]) && tok[pos + 1] == unit {
                total += kPos.firstIndex(of: tok[pos])! * mult
                pos += 2
                hasSen = hasSen || unit == "千"
            } else if pos < tok.count && tok[pos] == unit {
                total += mult
                pos += 1
                hasSen = hasSen || unit == "千"
            }
        }
        if pos < tok.count && kDigits19.contains(tok[pos]) {
            total += kPos.firstIndex(of: tok[pos])!
            pos += 1
        }
        if pos != tok.count { return nil }
        return (total, .place(hasSen))
    }

    /// 数を読む。数でなければ nil。漢数字の文法違反は PARSE。
    private static func readNum(_ s: S, _ i: Int) throws -> Num? {
        if i >= s.count { return nil }
        let c = s[i]
        if isDigit(c) {
            var j = i
            var v = 0
            while j < s.count && isDigit(s[j]) {
                v = min(v * 10 + Int(s[j].value - 0x30), valueCap)
                j += 1
            }
            return Num(arabic: true, value: v, form: .digits(j - i), next: j)
        }
        if isKanjiNum(c) {
            var j = i
            while j < s.count && isKanjiNum(s[j]) { j += 1 }
            guard let r = kanjiValue(Array(s[i..<j])) else { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
            return Num(arabic: false, value: r.0, form: r.1, next: j)
        }
        return nil
    }

    private static func digitCount(_ t: Num) -> Int {
        if case .digits(let n) = t.form { n } else { 0 }
    }

    /// 元号の書き出し。(元号, 読んだ長さ) か (nil, 0)
    private static func readEraPrefix(_ s: S) -> (EraRow?, Int) {
        for e in DatesCore.eras {
            let nm = Array(e.name.unicodeScalars)
            if startsWith(s, nm, at: 0) { return (e, 2) }
        }
        for e in DatesCore.eras where !s.isEmpty && s[0] == e.one { return (e, 1) }
        if let c = s.first, c.value < 128, (c.value >= 65 && c.value <= 90) || (c.value >= 97 && c.value <= 122) {
            let up = c.value >= 97 ? c.value - 32 : c.value
            for e in DatesCore.eras where up == e.abbr.value { return (e, 1) }
        }
        return (nil, 0)
    }

    /// 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE）
    private static func gregYearOk(_ t: Num) -> Bool {
        switch t.form {
        case .digits(let n): return n == 4
        case .pos(let n): return n == 4
        case .place(let sen): return sen
        }
    }

    /// 日付（年月日）か年月の書き方を読む。意味の検査はしない。(元号 or nil, 年 or 元年を 1, 月, 日 or nil)
    private static func scan(_ s: S, withDay: Bool) throws -> (EraRow?, Int, Int, Int?) {
        if withDay && s.count == 8 && DatesCore.isdig(s[0...]) {
            return (nil, DatesCore.digVal(s[0..<4]), DatesCore.digVal(s[4..<6]), DatesCore.digVal(s[6..<8]))
        }
        if !withDay && s.count == 6 && DatesCore.isdig(s[0...]) {
            return (nil, DatesCore.digVal(s[0..<4]), DatesCore.digVal(s[4..<6]), nil)
        }
        let (era, k) = readEraPrefix(s)
        var i = k
        var gan = false
        let yv: Int
        let yArabic: Bool
        if era != nil {
            if i < s.count && s[i] == "元" {
                gan = true
                yv = 1
                yArabic = false
                i += 1
            } else {
                guard let t = try readNum(s, i) else { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
                if t.arabic && digitCount(t) > 3 { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
                yArabic = t.arabic
                yv = t.value
                i = t.next
            }
        } else {
            guard let t = try readNum(s, i), gregYearOk(t) else { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
            yArabic = t.arabic
            yv = t.value
            i = t.next
        }
        if i >= s.count { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
        let sep = s[i]
        let marker: Bool
        if sep == "年" {
            marker = true
        } else if (sep == "." || sep == "/" || sep == "-") && !gan && yArabic {
            marker = false                    // 記号の区切りは半角の数だけ
        } else {
            throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable)
        }
        i += 1
        guard let tm = try readNum(s, i), !(tm.arabic && digitCount(tm) > 2), !(!marker && !tm.arabic) else {
            throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable)
        }
        let mv = tm.value
        i = tm.next
        var dv: Int? = nil
        if marker {
            if !(i < s.count && s[i] == "月") { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
            i += 1
            if withDay {
                guard let td = try readNum(s, i), !(td.arabic && digitCount(td) > 2) else { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
                dv = td.value
                i = td.next
                if !(i < s.count && s[i] == "日") { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
                i += 1
            }
        } else if withDay {
            if !(i < s.count && s[i] == sep) { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
            guard let td = try readNum(s, i + 1), td.arabic, digitCount(td) <= 2 else { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
            dv = td.value
            i = td.next
        }
        if i != s.count { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
        return (era, yv, mv, dv)
    }

    private static func resolveDate(_ era: EraRow?, _ yv: Int, _ m: Int, _ d: Int) throws -> Int {
        guard let era = era else {
            if m < 1 || m > 12 || d < 1 || d > DatesCore.dim(yv, m) { throw DatesCore.invalid(errorCode: ComErrorCodes.noSuchDate) }
            if yv < 1 || yv > 9999 { throw DatesCore.rangeError(errorCode: DatesErrorCodes.yearOutOfRange) }
            return DatesCore.toOrd(yv, m, d)
        }
        if yv < 1 { throw DatesCore.invalid(errorCode: DatesErrorCodes.badEraYear) }
        let gy = DatesCore.fromOrd(era.start).0 + yv - 1
        if m < 1 || m > 12 || d < 1 || d > DatesCore.dim(gy, m) { throw DatesCore.invalid(errorCode: ComErrorCodes.noSuchDate) }
        let n = DatesCore.toOrd(gy, m, d)
        if n < DatesCore.warekiMinOrd { throw DatesCore.rangeError(errorCode: DatesErrorCodes.warekiOutOfRange) }
        if n < era.start || (era.end != nil && n > era.end!) { throw DatesCore.invalid(errorCode: DatesErrorCodes.outsideEra) }
        if n > DatesCore.warekiMaxOrd { throw DatesCore.rangeError(errorCode: DatesErrorCodes.warekiOutOfRange) }
        return n
    }

    private static func parseDateOrd(_ text: String) throws -> Int {
        let (s0, wd) = stripWeekday(stripWs(norm(text)))
        if s0.isEmpty { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
        let s = try squeezeWs(s0)
        let (era, yv, m, d) = try scan(s, withDay: true)
        let n = try resolveDate(era, yv, m, d!)
        if let w = wd, DatesCore.isoWd(n) != w { throw DatesCore.invalid(errorCode: DatesTextErrorCodes.weekdayMismatch) }       // 曜日が日付と合わない
        return n
    }

    // ---------------------------------------------------------------- 書く
    private static func fmtEraYear(_ ey: Int, _ gan: Bool) -> String {
        (gan && ey == 1) ? "元" : String(ey)
    }

    private static let tokens: [S] = ["yyyy", "yy", "mm", "m", "dddd", "ddd", "dd", "d", "ggg", "gg", "g", "ee", "e", "E", "aaaa", "aaa"]
        .map { Array($0.unicodeScalars) }
        .sorted { $0.count > $1.count }

    private static func formatDateOrd(_ n: Int, _ pattern: String) throws -> String {
        let p = Array(pattern.unicodeScalars)
        let (y, m, d) = DatesCore.fromOrd(n)
        let wd = DatesCore.isoWd(n) - 1
        var out = ""
        var i = 0
        while i < p.count {
            let c = p[i]
            if c == "\"" {
                var j = i + 1
                while j < p.count && p[j] != "\"" { j += 1 }
                if j >= p.count { throw DatesCore.invalid(errorCode: DatesTextErrorCodes.unclosedQuote) }            // 決め: 閉じていない引用符は INVALID
                out += str(p[(i + 1)..<j])
                i = j + 1
                continue
            }
            var tok: String? = nil
            for t in tokens where startsWith(p, t, at: i) {
                tok = str(t)
                i += t.count
                break
            }
            guard let tk = tok else {
                out.unicodeScalars.append(c)
                i += 1
                continue
            }
            switch tk {
            case "yyyy": out += DatesCore.zpad(y, 4)
            case "yy": out += DatesCore.zpad(y % 100, 2)
            case "m": out += String(m)
            case "mm": out += DatesCore.zpad(m, 2)
            case "d": out += String(d)
            case "dd": out += DatesCore.zpad(d, 2)
            case "dddd": out += DatesCore.wdEn[wd]
            case "ddd": out += DatesCore.wdEn3[wd]
            case "aaaa": out += String(DatesCore.wdKanji[wd]) + "曜日"
            case "aaa": out += String(DatesCore.wdKanji[wd])
            default:
                let (e, ey) = try DatesCore.eraParts(n)
                switch tk {
                case "ggg": out += e.name
                case "gg": out += String(e.one)
                case "g": out += String(e.abbr)
                case "e": out += String(ey)
                case "ee": out += DatesCore.zpad(ey, 2)
                default: out += fmtEraYear(ey, true)
                }
            }
        }
        return out
    }

    private static func formatRangeOrd(_ a: Int, _ b: Int, _ style: Int) throws -> String {
        if style < 0 || style > 3 { throw DatesCore.invalid(errorCode: ComErrorCodes.badEnum) }
        if a > b { throw DatesCore.invalid(errorCode: DatesCalcErrorCodes.endBeforeStart) }
        if style == 0 || style == 1 {
            let (ay, am, ad) = DatesCore.fromOrd(a)
            let (by, bm, bd) = DatesCore.fromOrd(b)
            let left = "\(ay)年\(am)月\(ad)日"
            if style == 1 && a == b { return left }                      // 同じ日なら日付 1 つだけ
            let right: String
            if style == 0 || ay != by {
                right = "\(by)年\(bm)月\(bd)日"
            } else if am != bm {
                right = "\(bm)月\(bd)日"
            } else {
                right = "\(bd)日"
            }
            return left + "〜" + right
        }
        let (ea, eya) = try DatesCore.eraParts(a)
        let (eb, eyb) = try DatesCore.eraParts(b)
        let (_, am, ad) = DatesCore.fromOrd(a)
        let (_, bm, bd) = DatesCore.fromOrd(b)
        let left = "\(ea.name)\(fmtEraYear(eya, true))年\(am)月\(ad)日"
        if style == 3 && a == b { return left }
        let right: String
        if style == 2 || ea.index != eb.index || eya != eyb {
            right = "\(eb.name)\(fmtEraYear(eyb, true))年\(bm)月\(bd)日"
        } else if am != bm {
            right = "\(bm)月\(bd)日"
        } else {
            right = "\(bd)日"
        }
        return left + "〜" + right
    }

    private static func parseYearMonthText(_ text: String) throws -> String {
        var s = try squeezeWs(stripWs(norm(text)))
        if s.count > 1 && (s.last! == "分" || s.last! == "度") { s.removeLast() }      // 決め: `分` `度` はどの書き方の後ろにもつけてよい
        if s.isEmpty { throw DatesCore.parseError(errorCode: DatesTextErrorCodes.unreadable) }
        let (era, yv, m, _) = try scan(s, withDay: false)
        if m < 1 || m > 12 { throw DatesCore.invalid(errorCode: DatesCalcErrorCodes.badMonth) }
        guard let era = era else {
            if yv < 1 || yv > 9999 { throw DatesCore.rangeError(errorCode: DatesErrorCodes.yearOutOfRange) }
            return DatesCore.fmtYm(yv, m)
        }
        if yv < 1 { throw DatesCore.invalid(errorCode: DatesErrorCodes.badEraYear) }
        let gy = DatesCore.fromOrd(era.start).0 + yv - 1
        let first = DatesCore.toOrd(gy, m, 1), last = DatesCore.toOrd(gy, m, DatesCore.dim(gy, m))
        if last < DatesCore.warekiMinOrd { throw DatesCore.rangeError(errorCode: DatesErrorCodes.warekiOutOfRange) }
        if last < era.start || (era.end != nil && first > era.end!) { throw DatesCore.invalid(errorCode: DatesErrorCodes.outsideEra) }   // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
        if first > DatesCore.warekiMaxOrd { throw DatesCore.rangeError(errorCode: DatesErrorCodes.warekiOutOfRange) }
        return DatesCore.fmtYm(gy, m)
    }

    // ---------------------------------------------------------------- 公開
    /// 西暦・和暦・漢数字・曜日つきの日付を読んで `DatesDate` にする。
    public static func parseDate(_ text: String) throws -> DatesDate { do {
        return try DatesCore.dateOf(try parseDateOrd(text))
        } catch let lookError {
            throw lookAt(lookError, DatesTextErrorCodes.LOOK_TEXT_PARSE_DATE, [text])
        }
    }

    /// Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。
    public static func formatDate(_ date: DatesDate, _ pattern: String) throws -> String { do {
        return try formatDateOrd(try DatesCore.ordOf(date), pattern)
        } catch let lookError {
            throw lookAt(lookError, DatesTextErrorCodes.LOOK_TEXT_FORMAT_DATE, [date, pattern])
        }
    }

    /// 期間を文字にする。from が後なら INVALID。
    public static func formatRange(_ from: DatesDate, _ to: DatesDate, style: Int = 0) throws -> String { do {
        return try formatRangeOrd(try DatesCore.ordOf(from), try DatesCore.ordOf(to), style)
        } catch let lookError {
            throw lookAt(lookError, DatesTextErrorCodes.LOOK_TEXT_FORMAT_RANGE, [from, to, style])
        }
    }

    /// 年月を読んで `YYYY-MM` にする。
    public static func parseYearMonth(_ text: String) throws -> String { do {
        return try parseYearMonthText(text)
        } catch let lookError {
            throw lookAt(lookError, DatesTextErrorCodes.LOOK_TEXT_PARSE_YEAR_MONTH, [text])
        }
    }

    /// `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。
    public static func formatYearMonth(_ ym: String, style: Int = 0) throws -> String { do {
        let (y, m) = try DatesCore.parseYm(ym)
        if style == 0 { return "\(y)年\(m)月" }
        if style < 1 || style > 3 { throw DatesCore.invalid(errorCode: ComErrorCodes.badEnum) }
        let last = DatesCore.toOrd(y, m, DatesCore.dim(y, m))           // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
        let (e, ey) = try DatesCore.eraParts(last)
        if style == 1 { return "\(e.name)\(fmtEraYear(ey, true))年\(m)月" }
        if style == 2 { return String(e.abbr) + "\(ey).\(m)" }
        return String(e.abbr) + DatesCore.zpad(ey, 2) + "." + DatesCore.zpad(m, 2)
        } catch let lookError {
            throw lookAt(lookError, DatesTextErrorCodes.LOOK_TEXT_FORMAT_YEAR_MONTH, [ym, style])
        }
    }
}
