// 日時（time.datetime.*）。YYYY-MM-DD HH:MM。

public enum TimeDateTime {
    /// time.datetime.add_minutes の分の絶対値の上限
    static let addLimit = 10_000_000_000

    static func parseDt(_ text: String) throws -> Int {
        let s = cps(text)
        if s.count != 16 || s[10] != " " || s[13] != ":" || !s[11..<13].isAsciiDigits || !s[14..<16].isAsciiDigits {
            throw BizError.invalid("YYYY-MM-DD HH:MM の形ではありません", errorCode: TimeErrorCodes.datetimeFormat)
        }
        let n = try DatesCore.parseIso(Array(s[0..<10]))
        let h = s[11..<13].atoi
        let m = s[14..<16].atoi
        if h > 23 || m > 59 { throw BizError.invalid("時刻が不正です", errorCode: TimeErrorCodes.badDatetimeTime) }
        return n * 1440 + h * 60 + m
    }

    public static func addMinutes(_ text: String, _ minutes: Int) throws -> String { do {
        var t = try parseDt(text)
        if minutes < -addLimit || minutes > addLimit { throw BizError.range("分が大きすぎます", errorCode: TimeErrorCodes.addMinutesTooLarge) }
        t += minutes
        let n = Bz.floorDiv(t, 1440)
        let hm = Bz.floorMod(t, 1440)
        if n < DatesCore.minOrd || n > DatesCore.maxOrd { throw BizError.range("日時が範囲の外です", errorCode: TimeErrorCodes.datetimeOutOfRange) }
        return DatesCore.fmtDate(n) + " " + Txt.zpad(hm / 60, 2) + ":" + Txt.zpad(hm % 60, 2)
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DATETIME_ADD_MINUTES, [text, minutes])
        }
    }

    public static func diffMinutes(_ from: String, _ to: String) throws -> Int { do {
        let a = try parseDt(from)
        let b = try parseDt(to)
        return b - a
        } catch let lookError {
            throw lookAt(lookError, TimeErrorCodes.LOOK_DATETIME_DIFF_MINUTES, [from, to])
        }
    }
}
