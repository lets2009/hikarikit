// 数の読み取り（numtext.parse.*）。金額の書き方（¥・円・カンマ・△・漢数字まじり）を読む。

public enum NumtextParse {
    private typealias C = NumtextCore
    /// 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE）
    private static let textMax = 100
    private static let runIntMax = 18
    private static let runFracAmt = 6
    private static let runFracFixed = 18
    private static let signChars: [Unicode.Scalar] = ["-", "+", "\u{25B2}", "\u{25B3}"]
    private static let negMarks: [Unicode.Scalar] = ["-", "\u{25B2}", "\u{25B3}"]
    private static let yen = Unicode.Scalar(0xA5)!

    private static func isSp(_ c: Unicode.Scalar) -> Bool { c == " " || c.value == 0x3000 }

    private static func ltrim(_ s: ArraySlice<Unicode.Scalar>) -> ArraySlice<Unicode.Scalar> {
        var a = s.startIndex
        while a < s.endIndex && isSp(s[a]) { a += 1 }
        return s[a...]
    }

    private static func rtrim(_ s: ArraySlice<Unicode.Scalar>) -> ArraySlice<Unicode.Scalar> {
        var b = s.endIndex
        while b > s.startIndex && isSp(s[b - 1]) { b -= 1 }
        return s[s.startIndex..<b]
    }

    private static func trim(_ s: ArraySlice<Unicode.Scalar>) -> ArraySlice<Unicode.Scalar> { rtrim(ltrim(s)) }

    private static func stripWrappers(_ text: String) throws -> (Cps, Bool) {
        let raw = cps(text)
        if raw.count > textMax { throw BizError.parse("文字列が長すぎます", errorCode: NumtextErrorCodes.textTooLong) }
        let half = C.toHalf(text)
        var t = trim(half[...])
        var signs: [Unicode.Scalar] = []
        if t.count >= 2 && t.first == "(" && t.last == ")" {
            signs.append("(")
            t = trim(t.dropFirst().dropLast())
        }
        if let c = t.first, signChars.contains(c) {
            signs.append(c)
            t = ltrim(t.dropFirst())
        }
        var cur = false
        if t.first == yen {
            cur = true
            t = ltrim(t.dropFirst())
        }
        if let c = t.first, signChars.contains(c) {
            signs.append(c)
            t = ltrim(t.dropFirst())
        }
        if t.last == "円" {
            if cur { throw BizError.parse("¥ と 円 が両方あります", errorCode: NumtextErrorCodes.currencyMarkConflict) }
            t = rtrim(t.dropLast())
        }
        if signs.count > 1 { throw BizError.parse("符号が 2 つあります", errorCode: NumtextErrorCodes.tooManySigns) }
        let neg = signs.first.map { $0 == "(" || negMarks.contains($0) } ?? false
        return (Array(t), neg)
    }

    private static func isDig(_ c: Unicode.Scalar) -> Bool { c.value >= 0x30 && c.value <= 0x39 }

    /// pos から数字の並び（3 桁区切りのカンマ・小数部つき）を読む → (終わり, 整数部, 小数部)
    private static func matchNum(_ s: Cps, _ pos: Int) -> (Int, Cps, Cps)? {
        var r = 0
        while pos + r < s.count && isDig(s[pos + r]) { r += 1 }
        if r == 0 { return nil }
        var end = pos + r
        var ip = Array(s[pos..<end])
        if r <= 3 {
            var k = end
            var groups = 0
            var acc = ip
            while k + 4 <= s.count && s[k] == "," && isDig(s[k + 1]) && isDig(s[k + 2]) && isDig(s[k + 3]) {
                acc.append(s[k + 1]); acc.append(s[k + 2]); acc.append(s[k + 3])
                k += 4
                groups += 1
            }
            if groups >= 1 {
                end = k
                ip = acc
            }
        }
        var fp: Cps = []
        if end + 1 < s.count && s[end] == "." && isDig(s[end + 1]) {
            var k = end + 1
            while k < s.count && isDig(s[k]) { k += 1 }
            fp = Array(s[(end + 1)..<k])
            end = k
        }
        return (end, ip, fp)
    }

    private static func numValue(_ ip: Cps, _ fp: Cps, _ fracMax: Int, _ over: inout Bool) -> (Big, Int) {
        if ip.count > runIntMax || fp.count > fracMax {
            over = true
            return (.zero, 0)
        }
        return (Big.parseDigits((ip + fp).map { UInt8($0.value) }) ?? .zero, fp.count)
    }

    private static func smallUnit(_ c: Unicode.Scalar) -> Int? {
        switch c {
        case "千": return 3
        case "百": return 2
        case "十": return 1
        default: return nil
        }
    }

    private static func bigUnit(_ c: Unicode.Scalar) -> Int? {
        switch c {
        case "兆": return 3
        case "億": return 2
        case "万": return 1
        default: return nil
        }
    }

    private static func signed(_ v: Big, _ neg: Bool, _ limit: Int) throws -> Int {
        if v >= Big(limit) { throw BizError.range("範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        let x = v.asInt ?? 0
        return neg ? -x : x
    }

    public static func fixed(_ text: String, _ scale: Int, _ rounding: Int) throws -> Int { do {
        try Bz.checkRoundMode(rounding)
        if scale < 0 || scale > 9 { throw BizError.invalid("小数点以下の桁数が 0〜9 の外です", errorCode: BizcoreErrorCodes.badDigits) }
        let (body, neg) = try stripWrappers(text)
        guard let (end, ip, fp) = matchNum(body, 0), end == body.count else { throw BizError.parse("数字として読めません", errorCode: NumtextErrorCodes.notANumber) }
        var over = false
        let (u, f) = numValue(ip, fp, runFracFixed, &over)
        if over { throw BizError.range("桁数が多すぎます", errorCode: NumtextErrorCodes.tooManyDigits) }
        let v = try Bz.bigRoundDiv(u * Big.pow10(scale), Big.pow10(f), rounding)
        return try signed(v, neg, C.fixedLimit)
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_PARSE_FIXED, [text, scale, rounding])
        }
    }

    public static func amount(_ text: String, _ rounding: Int) throws -> Int { do {
        try Bz.checkRoundMode(rounding)
        let (b, neg) = try stripWrappers(text)
        if b.isEmpty { throw BizError.parse("数字がありません", errorCode: NumtextErrorCodes.notANumber) }
        var over = false
        let kScale = Big.pow10(runFracAmt)
        func numAt(_ pos: Int, _ over: inout Bool) -> (Big?, Int) {
            guard let (end, ip, fp) = matchNum(b, pos) else { return (nil, pos) }
            let (u, f) = numValue(ip, fp, runFracAmt, &over)
            return (u * Big.pow10(runFracAmt - f), end)
        }
        let n = b.count
        var pos = 0
        var lastBig = 4
        var total = Big.zero
        while true {
            var sec = Big.zero
            var lastSmall = 4
            var anyTerm = false
            while true {
                let (num, p) = numAt(pos, &over)
                pos = p
                if pos < n, let o = smallUnit(b[pos]) {
                    if o >= lastSmall { throw BizError.parse("単位の順序が不正です", errorCode: NumtextErrorCodes.badUnitOrder) }
                    let m = num ?? kScale
                    sec = sec + m * Big.pow10(o)
                    lastSmall = o
                    pos += 1
                    anyTerm = true
                    continue
                }
                if let nm = num {
                    sec = sec + nm
                    anyTerm = true
                }
                break
            }
            if !anyTerm { throw BizError.parse("数字がありません", errorCode: NumtextErrorCodes.notANumber) }
            if pos < n, let o = bigUnit(b[pos]) {
                if o >= lastBig { throw BizError.parse("単位の順序が不正です", errorCode: NumtextErrorCodes.badUnitOrder) }
                total = total + sec * Big.pow10(4 * o)
                lastBig = o
                pos += 1
                if pos == n { break }
                continue
            }
            total = total + sec
            if pos != n { throw BizError.parse("読めない文字があります", errorCode: NumtextErrorCodes.notANumber) }
            break
        }
        if over { throw BizError.range("桁数が多すぎます", errorCode: NumtextErrorCodes.tooManyDigits) }
        let v = try Bz.bigRoundDiv(total, kScale, rounding)
        return try signed(v, neg, C.amountLimit)
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_PARSE_AMOUNT, [text, rounding])
        }
    }
}
