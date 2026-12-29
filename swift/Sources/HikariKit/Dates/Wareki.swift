/// 和暦（元号）の変換。
///
/// 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
/// 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
public enum Wareki {

    /// 書式
    public enum Style: Int, CaseIterable {
        /// 令和元年5月1日
        case kanji = 0
        /// 令和1年5月1日
        case kanjiNum
        /// R1.5.1
        case alpha
        /// R01.05.01
        case alphaPad
    }

    /// 扱う最初の日
    public static let minDate = CalendarDate(unchecked: 1873, 1, 1)

    private static let shortKanji: [String] = ["明", "大", "昭", "平", "令"]

    /// 日付の元号。範囲外は RANGE
    public static func eraOf(_ date: CalendarDate) throws -> Era {
        if date < minDate {
            throw HikariKitDateError(.range, "1873-01-01 より前は扱えません", errorCode: DatesErrorCodes.warekiOutOfRange)
        }
        for e in Era.allCases.reversed() where !(date < e.start) {
            return e
        }
        throw HikariKitDateError(.range, "元号が見つかりません", errorCode: DatesErrorCodes.warekiOutOfRange) // 元号の表の更新に備えた守り
    }

    /// 和暦の年（元年は 1）
    public static func eraYear(_ date: CalendarDate) throws -> Int {
        date.year - (try eraOf(date)).start.year + 1
    }

    /// 元号・和暦年・月・日 → 日付。
    /// その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
    public static func toDate(era: Era, eraYear: Int, month: Int, day: Int) throws -> CalendarDate {
        if eraYear < 1 || eraYear > 9999 - era.start.year + 1 {
            throw HikariKitDateError(.invalid, "和暦の年が不正です", errorCode: DatesErrorCodes.badEraYear)
        }
        let y = era.start.year + eraYear - 1
        if month < 1 || month > 12 || day < 1 || day > CalendarDate.daysInMonth(year: y, month: month) {
            throw HikariKitDateError(.invalid, "存在しない日付です", errorCode: ComErrorCodes.noSuchDate)
        }
        let d = CalendarDate(unchecked: y, month, day)
        if d < minDate {
            throw HikariKitDateError(.range, "1873-01-01 より前は扱えません", errorCode: DatesErrorCodes.warekiOutOfRange)
        }
        if try eraOf(d) != era {
            throw HikariKitDateError(.invalid, "\(era.kanji)の期間外です", errorCode: DatesErrorCodes.outsideEra)
        }
        return d
    }

    /// 和暦の文字列にする
    public static func format(_ date: CalendarDate, style: Style = .kanji) throws -> String { do {
        let era = try eraOf(date)
        let ey = try eraYear(date)
        let m = date.month
        let d = date.day
        switch style {
        case .kanji:
            return era.kanji + (ey == 1 ? "元" : String(ey)) + "年\(m)月\(d)日"
        case .kanjiNum:
            return era.kanji + "\(ey)年\(m)月\(d)日"
        case .alpha:
            return era.letter + "\(ey).\(m).\(d)"
        case .alphaPad:
            return era.letter + pad(ey, 2) + "." + pad(m, 2) + "." + pad(d, 2)
        }
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_WAREKI_FORMAT, [date, style])
        }
    }

    /// 和暦の文字列を読む。
    ///
    ///     令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
    ///     R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
    ///
    /// 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
    public static func parse(_ text: String) throws -> CalendarDate { do {
        var s = normalize(text)
        if s.count == 7, s[0].value >= 0x31, s[0].value <= 0x35, s.allSatisfy({ $0.value >= 0x30 && $0.value <= 0x39 }) {
            // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
            let letter = Array(String(Era.allCases[Int(s[0].value) - 0x31].letter).unicodeScalars)
            let dot: [Unicode.Scalar] = ["."]
            s = letter + s[1...2] + dot + s[3...4] + dot + s[5...6]
        }
        var pos = 0

        var era: Era?
        for e in Era.allCases {
            let k = Array(e.kanji.unicodeScalars)
            if hasPrefix(s, k, at: 0) {
                era = e
                pos = k.count
                break
            }
        }
        if era == nil {
            for (i, sk) in shortKanji.enumerated() {
                let k = Array(sk.unicodeScalars)
                if hasPrefix(s, k, at: 0) {
                    era = Era.allCases[i]
                    pos = 1
                    break
                }
            }
        }
        if era == nil, let first = s.first, first.value < 0x80 {
            var c = first.value
            if c >= 0x61 && c <= 0x7A { c -= 0x20 }
            for e in Era.allCases where Array(e.letter.unicodeScalars)[0].value == c {
                era = e
                pos = 1
                break
            }
        }
        guard let eraFound = era else { throw parseError(text) }

        var ey: Int
        if hasPrefix(s, [Unicode.Scalar(0x5143)!], at: pos) { // 元
            ey = 1
            pos += 1
        } else {
            ey = try readNumber(s, &pos, text)
        }
        let sep1 = readSeparator(s, &pos, 0x5E74) // 年
        if sep1 == 0 { throw parseError(text) }
        let m = try readNumber(s, &pos, text)
        let sep2 = readSeparator(s, &pos, 0x6708) // 月
        if sep2 == 0 || sep1 != sep2 { throw parseError(text) }
        let d = try readNumber(s, &pos, text)
        if sep1 == 1 && hasPrefix(s, [Unicode.Scalar(0x65E5)!], at: pos) { // 日
            pos += 1
        }
        if pos != s.count { throw parseError(text) }
        return try toDate(era: eraFound, eraYear: ey, month: m, day: d)
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_WAREKI_PARSE, [text])
        }
    }

    private static func hasPrefix(_ s: [Unicode.Scalar], _ p: [Unicode.Scalar], at: Int) -> Bool {
        if at + p.count > s.count { return false }
        for i in 0..<p.count where s[at + i] != p[i] { return false }
        return true
    }

    /// 全角英数記号→半角、空白を除く
    private static func normalize(_ text: String) -> [Unicode.Scalar] {
        var out: [Unicode.Scalar] = []
        for u in text.unicodeScalars {
            var c = u.value
            if c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x3000 {
                continue
            }
            if c >= 0xFF01 && c <= 0xFF5E {
                c = c - 0xFF01 + 0x21
            }
            out.append(Unicode.Scalar(c)!)
        }
        return out
    }

    private static func readNumber(_ s: [Unicode.Scalar], _ pos: inout Int, _ original: String) throws -> Int {
        var p = pos
        var v = 0
        var n = 0
        while p < s.count, s[p].value >= 0x30, s[p].value <= 0x39 {
            if n >= 4 { throw parseError(original) }
            v = v * 10 + Int(s[p].value - 0x30)
            p += 1
            n += 1
        }
        if n == 0 { throw parseError(original) }
        pos = p
        return v
    }

    /// 1=漢字, 2=記号, 0=なし
    private static func readSeparator(_ s: [Unicode.Scalar], _ pos: inout Int, _ kanji: UInt32) -> Int {
        if pos >= s.count { return 0 }
        let c = s[pos].value
        if c == kanji {
            pos += 1
            return 1
        }
        if c == 0x2E || c == 0x2F || c == 0x2D { // . / -
            pos += 1
            return 2
        }
        return 0
    }

    private static func parseError(_ text: String) -> HikariKitDateError {
        HikariKitDateError(.parse, "和暦として読めません", errorCode: DatesErrorCodes.warekiUnreadable)
    }
}
