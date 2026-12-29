// 時間（分）（time.duration.*）。

public enum TimeDuration {
    /// 時間の上限（99999 時間 59 分）
    static let durMax = 5_999_999
    /// 秒の上限
    static let secMax = (durMax + 1) * 60 - 1

    static func durationMinutes(_ text: String) throws -> Int {
        let s = TimeText.read(text)
        let bad = BizError.parse("読み取れません", errorCode: TimeErrorCodes.unreadable)
        if s.contains(":") {
            let (h, _, mm) = s.partition(cps(":"))
            if !((1...5).contains(h.count) && h.isAsciiDigits && mm.count == 2 && mm.isAsciiDigits) { throw bad }
            if mm.atoi > 59 { throw BizError.invalid("分は 00〜59 です", errorCode: TimeErrorCodes.minuteOver59) }
            return h.atoi * 60 + mm.atoi
        }
        if s.contains(seq: cps("時間")) {
            let (hp, _, rest) = s.partition(cps("時間"))
            if hp.contains(".") {
                let (ip, _, fp) = hp.partition(cps("."))
                if !rest.isEmpty || !ip.isAsciiDigits || ip.count > 5 || !fp.isAsciiDigits { throw bad }
                if fp.count > 4 { throw BizError.invalid("小数点以下は 4 桁までです", errorCode: BizcoreErrorCodes.tooManyDecimals) }
                let d = try Bz.pow10(fp.count)
                let num = (ip.atoi * d + fp.atoi) * 60
                if num % d != 0 { throw BizError.invalid("分で割り切れません（丸めるなら from_decimal）", errorCode: TimeErrorCodes.notWholeMinute) }
                return num / d
            }
            if !(hp.isAsciiDigits && hp.count <= 5) { throw bad }
            let h = hp.atoi
            if rest.isEmpty { return h * 60 }
            if rest == cps("半") { return h * 60 + 30 }
            if rest.endsWith(cps("分")), (1...2).contains(rest.count - 1), rest.dropLast().isAsciiDigits {
                let m = rest.dropLast().atoi
                if m > 59 { throw BizError.invalid("分は 0〜59 です", errorCode: TimeErrorCodes.minuteOver59) }
                return h * 60 + m
            }
            throw bad
        }
        if s.endsWith(cps("分")), (1...7).contains(s.count - 1), s.dropLast().isAsciiDigits {
            let v = s.dropLast().atoi
            if v > durMax { throw BizError.range("時間が大きすぎます", errorCode: TimeErrorCodes.durationOutOfRange) }
            return v
        }
        throw bad
    }

    /// 時間の書き方（1:30・1時間30分・90分・1.5時間 など）→ 分。読めない形は !PARSE、割り切れない小数は !INVALID、99999 時間 59 分の外は !RANGE
    public static func parse(_ text: String) throws -> Int { do {
        let v = try durationMinutes(text)
        if v > durMax { throw BizError.range("時間が大きすぎます", errorCode: TimeErrorCodes.durationOutOfRange) }
        return v
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_PARSE, [text])
        }
    }

    public static func format(_ minutes: Int, _ style: Int) throws -> String { do {
        if style < 0 || style > 3 { throw BizError.invalid("書き方の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        if minutes < 0 || minutes > durMax { throw BizError.range("分は 0〜5999999 です", errorCode: TimeErrorCodes.durationOutOfRange) }
        let h = minutes / 60
        let m = minutes % 60
        switch style {
        case 0: return "\(h):" + Txt.zpad(m, 2)
        case 1: return Txt.zpad(h, 2) + ":" + Txt.zpad(m, 2)
        case 2: return "\(h)時間\(m)分"
        default:
            if h == 0 { return "\(m)分" }
            return m == 0 ? "\(h)時間" : "\(h)時間\(m)分"
        }
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_FORMAT, [minutes, style])
        }
    }

    public static func toDecimal(_ minutes: Int, _ digits: Int, _ mode: Int) throws -> String { do {
        try Bz.checkRoundMode(mode)
        if digits < 0 || digits > 4 { throw BizError.invalid("桁数は 0〜4 です", errorCode: TimeErrorCodes.badDecimalDigits) }
        if minutes < 0 || minutes > durMax { throw BizError.range("分は 0〜5999999 です", errorCode: TimeErrorCodes.durationOutOfRange) }
        let d = try Bz.pow10(digits)
        let v = try Bz.roundDiv(minutes * d, 60, mode)
        if digits == 0 { return String(v) }
        return "\(v / d)." + Txt.zpad(v % d, digits)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_TO_DECIMAL, [minutes, digits, mode])
        }
    }

    public static func fromDecimal(_ text: String, _ mode: Int) throws -> Int { do {
        try Bz.checkRoundMode(mode)
        let s = TimeText.read(text)
        let (ip, dot, fp) = s.partition(cps("."))
        if !ip.isAsciiDigits || (!dot.isEmpty && !fp.isAsciiDigits) { throw BizError.parse("読み取れません", errorCode: TimeErrorCodes.unreadable) }
        if fp.count > 4 { throw BizError.invalid("小数点以下は 4 桁までです", errorCode: BizcoreErrorCodes.tooManyDecimals) }
        if ip.count > 5 { throw BizError.range("時間が大きすぎます", errorCode: TimeErrorCodes.durationOutOfRange) }
        let d = try Bz.pow10(fp.count)
        let f = dot.isEmpty ? 0 : fp.atoi
        return try Bz.roundDiv((ip.atoi * d + f) * 60, d, mode)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_FROM_DECIMAL, [text, mode])
        }
    }

    public static func hmsToSeconds(_ text: String) throws -> Int { do {
        let s = TimeText.read(text)
        let parts = s.splitBy(cps(":"))
        if parts.count != 3 { throw BizError.parse("読み取れません", errorCode: TimeErrorCodes.unreadable) }
        let h = parts[0], m = parts[1], sec = parts[2]
        if !((1...5).contains(h.count) && h.isAsciiDigits && m.count == 2 && m.isAsciiDigits && sec.count == 2 && sec.isAsciiDigits) {
            throw BizError.parse("読み取れません", errorCode: TimeErrorCodes.unreadable)
        }
        if m.atoi > 59 || sec.atoi > 59 { throw BizError.invalid("分・秒は 00〜59 です", errorCode: TimeErrorCodes.minuteOver59) }
        return h.atoi * 3600 + m.atoi * 60 + sec.atoi
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_HMS_TO_SECONDS, [text])
        }
    }

    public static func secondsToHms(_ seconds: Int) throws -> String { do {
        if seconds < 0 || seconds > secMax { throw BizError.range("秒は 0〜359999999 です", errorCode: TimeErrorCodes.durationOutOfRange) }
        return "\(seconds / 3600):" + Txt.zpad(seconds / 60 % 60, 2) + ":" + Txt.zpad(seconds % 60, 2)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_SECONDS_TO_HMS, [seconds])
        }
    }

    public static func roundMinutes(_ minutes: Int, _ unit: Int, _ mode: Int) throws -> Int { do {
        try Bz.checkRoundMode(mode)
        if unit < 1 || unit > 1440 { throw BizError.invalid("単位は 1〜1440 分です", errorCode: TimeErrorCodes.badRoundUnit) }
        if minutes < 0 || minutes > durMax { throw BizError.range("分は 0〜5999999 です", errorCode: TimeErrorCodes.durationOutOfRange) }
        return try Bz.roundDiv(minutes, unit, mode) * unit
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DURATION_ROUND_MINUTES, [minutes, unit, mode])
        }
    }
}
