// 時刻（time.clock.*）。HH:MM（00:00〜47:59）の読み書き。

public enum TimeClock {
    /// 時刻の上限（47:59 を 0:00 からの分で）
    static let clockMax = 2879
    /// time.clock.add_minutes の分の絶対値の上限
    static let addLimit = 10_000_000

    /// 時刻の文字列（00:00〜47:59）→ 分。形の誤りは !INVALID、分が 59 を超えるのは !INVALID、時が 47 を超えるのは !RANGE
    static func clockMinutes(_ text: String) throws -> Int {
        let r = cps(text)
        if r.count != 5 || r[2] != ":" || !r[0..<2].isAsciiDigits || !r[3..<5].isAsciiDigits {
            throw BizError.invalid("HH:MM の形ではありません", errorCode: TimeErrorCodes.clockFormat)
        }
        let h = r[0..<2].atoi
        let m = r[3..<5].atoi
        if m > 59 { throw BizError.invalid("分は 00〜59 です", errorCode: TimeErrorCodes.minuteOver59) }
        if h > 47 { throw BizError.range("時は 00〜47 です", errorCode: TimeErrorCodes.clockHourOutOfRange) }
        return h * 60 + m
    }

    static func formatClock(_ t: Int) -> String { Txt.zpad(t / 60, 2) + ":" + Txt.zpad(t % 60, 2) }

    /// 書き方のいろいろ（13:30・午後1時30分・1時半・1330 など）を HH:MM にそろえる
    public static func parse(_ text: String) throws -> String { do {
        var s = TimeText.read(text)
        var ampm = -1
        if s.startsWith(cps("午前")) {
            ampm = 0
            s.removeFirst(2)
        } else if s.startsWith(cps("午後")) {
            ampm = 1
            s.removeFirst(2)
        }
        let bad = BizError.parse("読み取れません", errorCode: TimeErrorCodes.unreadable)
        var hh: Int
        var m: Int
        if s.contains(":") {
            let (h, _, mm) = s.partition(cps(":"))
            if !((1...2).contains(h.count) && h.isAsciiDigits && mm.count == 2 && mm.isAsciiDigits) { throw bad }
            hh = h.atoi
            m = mm.atoi
        } else if s.contains("時") {
            let (h, _, rest) = s.partition(cps("時"))
            if !((1...2).contains(h.count) && h.isAsciiDigits) { throw bad }
            hh = h.atoi
            if rest.isEmpty {
                m = 0
            } else if rest == cps("半") {
                m = 30
            } else if rest.endsWith(cps("分")), (1...2).contains(rest.count - 1), rest.dropLast().isAsciiDigits {
                m = rest.dropLast().atoi
            } else {
                throw bad
            }
        } else if s.count == 4 && s.isAsciiDigits && ampm < 0 {
            hh = s[0..<2].atoi
            m = s[2..<4].atoi
        } else {
            throw bad
        }
        if m > 59 { throw BizError.invalid("分は 00〜59 です", errorCode: TimeErrorCodes.minuteOver59) }
        if ampm >= 0 {
            if hh > 11 { throw BizError.invalid("午前・午後は 0〜11 時です", errorCode: TimeErrorCodes.badAmpmHour) }
            hh += 12 * ampm
        } else if hh > 47 {
            throw BizError.range("時は 00〜47 です", errorCode: TimeErrorCodes.clockHourOutOfRange)
        }
        return formatClock(hh * 60 + m)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_PARSE, [text])
        }
    }

    /// HH:MM の時刻を書き方の番号 style（0〜4）で書く
    public static func format(_ t: String, _ style: Int) throws -> String { do {
        if style < 0 || style > 4 { throw BizError.invalid("書き方の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let x = try clockMinutes(t)
        let h = x / 60
        let m = x % 60
        switch style {
        case 0: return Txt.zpad(h, 2) + ":" + Txt.zpad(m, 2)
        case 1: return "\(h):" + Txt.zpad(m, 2)
        case 2: return "\(h)時\(m)分"
        case 3:
            if m == 0 { return "\(h)時" }
            if m == 30 { return "\(h)時半" }
            return "\(h)時\(m)分"
        default:
            if h >= 24 { throw BizError.range("午前・午後は 24 時未満だけです", errorCode: TimeErrorCodes.ampmNotAllowed) }
            return (h >= 12 ? "午後" : "午前") + "\(h % 12)時\(m)分"
        }
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_FORMAT, [t, style])
        }
    }

    public static func toMinutes(_ t: String) throws -> Int { do { return try clockMinutes(t)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_TO_MINUTES, [t])
        }
    }

    public static func fromMinutes(_ minutes: Int) throws -> String { do {
        if minutes < 0 || minutes > clockMax { throw BizError.range("分は 0〜2879 です", errorCode: TimeErrorCodes.clockResultOutOfRange) }
        return formatClock(minutes)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_FROM_MINUTES, [minutes])
        }
    }

    public static func diffMinutes(_ from: String, _ to: String, _ overnight: Bool) throws -> Int { do {
        let x = try clockMinutes(from)
        let y = try clockMinutes(to)
        if y < x {
            if !overnight { throw BizError.invalid("終了が開始より前です", errorCode: TimeErrorCodes.timePeriodReversed) }
            return y + 1440 - x
        }
        return y - x
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_DIFF_MINUTES, [from, to, overnight])
        }
    }

    public static func addMinutes(_ t: String, _ minutes: Int) throws -> String { do {
        let x = try clockMinutes(t)
        if minutes < -addLimit || minutes > addLimit { throw BizError.range("分が大きすぎます", errorCode: TimeErrorCodes.addMinutesTooLarge) }
        let v = x + minutes
        if v < 0 || v > clockMax { throw BizError.range("結果が 00:00〜47:59 の外です", errorCode: TimeErrorCodes.clockResultOutOfRange) }
        return formatClock(v)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_ADD_MINUTES, [t, minutes])
        }
    }

    public static func overlapMinutes(_ aFrom: String, _ aTo: String, _ bFrom: String, _ bTo: String) throws -> Int { do {
        let x1 = try clockMinutes(aFrom)
        let x2 = try clockMinutes(aTo)
        let y1 = try clockMinutes(bFrom)
        let y2 = try clockMinutes(bTo)
        if x1 > x2 || y1 > y2 { throw BizError.invalid("開始が終了より後です", errorCode: TimeErrorCodes.timePeriodReversed) }
        return max(0, min(x2, y2) - max(x1, y1))
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_CLOCK_OVERLAP_MINUTES, [aFrom, aTo, bFrom, bTo])
        }
    }
}
