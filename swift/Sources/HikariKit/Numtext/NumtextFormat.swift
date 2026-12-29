// 数の書き出し（numtext.format.*）。

public enum NumtextFormat {
    private typealias C = NumtextCore

    public static func fixed(_ value: Int, _ scale: Int, _ withComma: Bool) throws -> String { do {
        try Bz.checkLongArg(value)
        if scale < 0 || scale > 18 { throw BizError.invalid("小数点以下の桁数が 0〜18 の外です", errorCode: NumtextErrorCodes.scaleOutOfRange) }
        var s = Array(String(value.magnitude).utf8)
        if s.count < scale + 1 { s = [UInt8](repeating: 0x30, count: scale + 1 - s.count) + s }
        var ip: String
        var fp = ""
        if scale > 0 {
            ip = String(decoding: s[0..<(s.count - scale)], as: UTF8.self)
            fp = String(decoding: s[(s.count - scale)...], as: UTF8.self)
        } else {
            ip = String(decoding: s, as: UTF8.self)
        }
        if withComma { ip = C.commas(ip) }
        var out = ip
        if scale > 0 { out += "." + fp }
        if value < 0 { out = "-" + out }
        return out
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FORMAT_FIXED, [value, scale, withComma])
        }
    }

    public static func negative(_ amount: Int, _ style: Int) throws -> String { do {
        try C.checkEnum(style, 4)
        try Bz.checkLongArg(amount)
        let s = C.commas(String(amount.magnitude))
        if amount >= 0 { return s }
        switch style {
        case 0: return "-" + s
        case 1: return "▲" + s
        case 2: return "△" + s
        default: return "(" + s + ")"
        }
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FORMAT_NEGATIVE, [amount, style])
        }
    }

    public static func manOku(_ amount: Int, _ style: Int) throws -> String { do {
        try C.checkEnum(style, 2)
        try Bz.checkLongArg(amount)
        let a = amount < 0 ? -amount : amount
        if a >= C.kanjiLimit { throw BizError.range("範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        let parts: [(Int, String)] = [(a / C.pow10(12), "兆"), (a / C.pow10(8) % 10000, "億"), (a / 10000 % 10000, "万"), (a % 10000, "")]
        var s = ""
        for (v, u) in parts where v != 0 { s += C.commas(String(v)) + u }
        if s.isEmpty { s = "0" }
        if style == 1 { s += "円" }
        if amount < 0 { s = "-" + s }
        return s
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FORMAT_MAN_OKU, [amount, style])
        }
    }

    public static func toUnit(_ amount: Int, _ unit: Int, _ scale: Int, _ rounding: Int) throws -> Int { do {
        try C.checkEnum(unit, 6)
        try Bz.checkRoundMode(rounding)
        try Bz.checkLongArg(amount)
        if scale < 0 || scale > 9 { throw BizError.invalid("小数点以下の桁数が 0〜9 の外です", errorCode: BizcoreErrorCodes.badDigits) }
        if amount.magnitude >= UInt(C.amountLimit) { throw BizError.range("金額が範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        return try Bz.muldiv(amount, C.pow10(scale), C.unitFactor[unit], rounding, limit: C.fixedLimit - 1, rangeCode: NumtextErrorCodes.valueOutOfRange)
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FORMAT_TO_UNIT, [amount, unit, scale, rounding])
        }
    }

    public static func fromUnit(_ value: Int, _ scale: Int, _ unit: Int, _ rounding: Int) throws -> Int { do {
        try C.checkEnum(unit, 6)
        try Bz.checkRoundMode(rounding)
        try Bz.checkLongArg(value)
        if scale < 0 || scale > 9 { throw BizError.invalid("小数点以下の桁数が 0〜9 の外です", errorCode: BizcoreErrorCodes.badDigits) }
        if value.magnitude >= UInt(C.fixedLimit) { throw BizError.range("値が範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        return try Bz.muldiv(value, C.unitFactor[unit], C.pow10(scale), rounding, limit: C.amountLimit - 1, rangeCode: NumtextErrorCodes.valueOutOfRange)
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FORMAT_FROM_UNIT, [value, scale, unit, rounding])
        }
    }
}
