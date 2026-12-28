// 締め・支払い・契約の期間（dates.terms.*）の共通の部品（内部用）。日付は通日（0001-01-01 = 1）で計算する。

typealias TermsCal = CompanyCalendar.Cal

enum TermsCore {
    /// 一覧の要素の上限
    static let listLimit = 3700
    /// 月の一覧の上限（100 年）
    static let monthLimit = 1200
    /// 更新の回数の上限
    static let renewLimit = 10000
    /// 期間の上限（1,000 年）
    static let termMonthsMax = 12000
    /// 期間の上限（日）
    static let termDaysMax = 3_660_000
    static let siteDaysMax = 3650
    static let siteMonthsMax = 120
    static let kaChars: [Unicode.Scalar] = ["か", "ヶ", "ケ", "カ", "ヵ", "箇"]
    static let amountMaxProrate = 1_000_000_000_000

    /// 全角の英数字を半角にして、空白（半角の空白・タブ・CR・LF）をすべて取り除く
    static func squash(_ text: String) -> Cps {
        cps(Bz.fullwidthAsciiToHalf(text)).filter { !($0 == " " || $0 == "\t" || $0 == "\r" || $0 == "\n") }
    }

    static func hasAt(_ s: Cps, _ i: Int, _ w: String) -> Bool {
        let wr = cps(w)
        if i < 0 || i + wr.count > s.count { return false }
        for k in 0..<wr.count where s[i + k] != wr[k] { return false }
        return true
    }

    static func isDigit(_ c: Unicode.Scalar) -> Bool { c.value >= 0x30 && c.value <= 0x39 }

    /// i から続く ASCII の数字（maxlen 桁まで）→ (値, 次の位置)。数字が無いか長すぎれば !PARSE
    static func digitsAt(_ s: Cps, _ i: Int, _ maxlen: Int) throws -> (Int, Int) {
        var j = i
        while j < s.count && isDigit(s[j]) { j += 1 }
        if j == i || j - i > maxlen { throw BizError.parse("読み取れません", errorCode: DatesTermsErrorCodes.unreadable) }
        return (s[i..<j].atoi, j)
    }

    /// y 年 m 月の締め日（c が 0 か月の日数以上なら月末）の通日
    static func closeOf(_ y: Int, _ m: Int, _ c: Int) -> Int {
        let dm = DatesCore.dim(y, m)
        if c == 0 || c >= dm { return DatesCore.toOrd(y, m, dm) }
        return DatesCore.toOrd(y, m, c)
    }

    /// n 以後で最初の締め日（その日を含む）
    static func closingOrd(_ n: Int, _ c: Int) throws -> Int {
        let (y, m, _) = DatesCore.fromOrd(n)
        let e = closeOf(y, m, c)
        if n <= e { return e }
        let (y2, m2) = try DatesCore.ymAdd(y, m, 1)
        return closeOf(y2, m2, c)
    }

    static func needEnum(_ v: Int, _ allowed: [Int]) throws {
        if !allowed.contains(v) { throw BizError.invalid("番号が不正です", errorCode: ComErrorCodes.badEnum) }
    }

    /// 営業日でなければ、mode（0 そのまま・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌））に寄せる
    static func adjustDay(_ cal: TermsCal, _ n: Int, _ mode: Int) throws -> Int {
        if mode == 0 { return n }
        if try CompanyCalendar.isBd(cal, n) { return n }
        if mode == 1 { return try CompanyCalendar.step(cal, n, 1) }
        if mode == 2 { return try CompanyCalendar.step(cal, n, -1) }
        let (y, m, _) = DatesCore.fromOrd(n)
        func same(_ x: Int) -> Bool {
            let (a, b, _) = DatesCore.fromOrd(x)
            return a == y && b == m
        }
        if mode == 3 {
            let f = try CompanyCalendar.step(cal, n, 1)
            if same(f) { return f }
            return try CompanyCalendar.step(cal, n, -1)
        }
        let p = try CompanyCalendar.step(cal, n, -1)
        if same(p) { return p }
        return try CompanyCalendar.step(cal, n, 1)
    }

    static func parseCalendar(_ text: String) throws -> TermsCal { try CompanyCalendar.parseCalendar(text) }
}
