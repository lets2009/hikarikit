// 漢数字（numtext.kanji.*）。

public enum NumtextKanji {
    private static let kanjiMax = 60

    private static func kd(_ c: Unicode.Scalar) -> Int? {
        switch c {
        case "〇": return 0
        case "一", "壱": return 1
        case "二", "弐": return 2
        case "三", "参": return 3
        case "四": return 4
        case "五": return 5
        case "六": return 6
        case "七": return 7
        case "八": return 8
        case "九": return 9
        default: return nil
        }
    }

    private static func ks(_ c: Unicode.Scalar) -> Int? {
        switch c {
        case "十", "拾": return 1
        case "百": return 2
        case "千": return 3
        default: return nil
        }
    }

    private static func kb(_ c: Unicode.Scalar) -> Int? {
        switch c {
        case "万": return 1
        case "億": return 2
        case "兆": return 3
        default: return nil
        }
    }

    public static func parse(_ text: String) throws -> Int { do {
        var t = cps(text)
        if t.count > kanjiMax { throw BizError.parse("文字列が長すぎます", errorCode: NumtextErrorCodes.textTooLong) }
        if t.first == "金" { t.removeFirst() }
        if t.endsWith(cps("円也")) {
            t.removeLast(2)
        } else if t.last == "円" {
            t.removeLast()
        }
        if t.isEmpty { throw BizError.parse("数字がありません", errorCode: NumtextErrorCodes.notANumber) }
        if t == cps("零") { return 0 }
        if t.allSatisfy({ kd($0) != nil }) {
            if t.count > 16 { throw BizError.range("桁数が多すぎます", errorCode: NumtextErrorCodes.tooManyDigits) }
            return t.reduce(0) { $0 * 10 + (kd($1) ?? 0) }
        }
        let n = t.count
        var pos = 0
        var lastBig = 4
        var total = 0
        while true {
            var sec = 0
            var lastSmall = 4
            var anyTerm = false
            while true {
                var d = -1
                if pos < n && t[pos] != "〇", let v = kd(t[pos]) {
                    d = v
                    pos += 1
                }
                if pos < n, let o = ks(t[pos]) {
                    if o >= lastSmall { throw BizError.parse("単位の順序が不正です", errorCode: NumtextErrorCodes.badUnitOrder) }
                    let m = d >= 0 ? d : 1
                    sec += m * NumtextCore.pow10(o)
                    lastSmall = o
                    pos += 1
                    anyTerm = true
                    continue
                }
                if d >= 0 {
                    sec += d
                    anyTerm = true
                }
                break
            }
            if !anyTerm { throw BizError.parse("数字がありません", errorCode: NumtextErrorCodes.notANumber) }
            if pos < n, let o = kb(t[pos]) {
                if o >= lastBig { throw BizError.parse("単位の順序が不正です", errorCode: NumtextErrorCodes.badUnitOrder) }
                total += sec * NumtextCore.pow10(4 * o)
                lastBig = o
                pos += 1
                if pos == n { break }
                continue
            }
            total += sec
            if pos != n { throw BizError.parse("読めない文字があります", errorCode: NumtextErrorCodes.notANumber) }
            break
        }
        return total
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_KANJI_PARSE, [text])
        }
    }

    public static func toPositional(_ number: Int) throws -> String { do {
        try Bz.checkLongArg(number)
        if number < 0 || number >= NumtextCore.kanjiLimit { throw BizError.range("範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        let digits = Array("〇一二三四五六七八九".unicodeScalars)
        return str(String(number).utf8.map { digits[Int($0 - 0x30)] })
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_KANJI_TO_POSITIONAL, [number])
        }
    }
}
