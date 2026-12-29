// 値の変換（migrate.value.*）。

public enum MigrateValue {
    private typealias M = Mg

    private static func needMode4(_ m: Int) throws -> Int {
        if m < 0 || m > 3 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        return m
    }

    public static func isBlank(_ t: String) throws -> Bool { M.isBlank(t) }

    public static func parseBool(_ t: String) throws -> Bool? { do { return try M.parseBool(t)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_PARSE_BOOL, [t])
        }
    }

    public static func parseNumber(_ t: String, _ mode: Int) throws -> String { do {
        if mode < 0 || mode > 2 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let d = try M.readNumber(t, mode)
        return M.fmtDec(d.v, d.s)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_PARSE_NUMBER, [t, mode])
        }
    }

    public static func setScale(_ t: String, _ scale: Int, _ mode: Int) throws -> String { do { return try setScaleInner(t, scale, mode)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_SET_SCALE, [t, scale, mode])
        }
    }

    static func setScaleInner(_ t: String, _ scale: Int, _ mode: Int) throws -> String {
        if scale < 0 || scale > 18 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        let m = try needMode4(mode)
        let d = try M.readNumber(t, 0)
        let r = try M.rescale(d.v, d.s, scale, m)
        if M.nDigits(r) > M.maxDigits { throw BizError.range(errorCode: MigrateErrorCodes.numberTooLong) }
        return M.fmtDec(r, scale)
    }

    public static func fitDecimal(_ t: String, _ prec: Int, _ scale: Int, _ mode: Int) throws -> String { do {
        if prec < 1 || prec > M.maxDigits || scale < 0 || scale > prec { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        let m = try needMode4(mode)
        let d = try M.readNumber(t, 0)
        let r = try M.rescale(d.v, d.s, scale, m)
        let (ip, _) = r.abs.quoRem(Big.pow10(scale))
        let n = ip.isZero ? 0 : ip.description.utf8.count
        if n > prec - scale { throw BizError.range(errorCode: MigrateErrorCodes.decimalOverflow) }
        return M.fmtDec(r, scale)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_FIT_DECIMAL, [t, prec, scale, mode])
        }
    }

    public static func fitInt(_ t: String, _ bits: Int, _ signed: Bool) throws -> String { do {
        if bits != 8 && bits != 16 && bits != 32 && bits != 64 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let d = try M.readNumber(t, 1)
        let one = Big.one
        let (lo, hi) = signed ? (one.shl(bits - 1).negated, one.shl(bits - 1) - one) : (Big.zero, one.shl(bits) - one)
        if d.v < lo || d.v > hi { throw BizError.range(errorCode: MigrateErrorCodes.intOverflow) }
        return d.v.description
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_FIT_INT, [t, bits, signed])
        }
    }

    public static func length(_ t: String, _ unit: Int) throws -> Int { do {
        if unit < 0 || unit > 2 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        return try M.textLength(t, unit)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_LENGTH, [t, unit])
        }
    }

    public static func fitText(_ t: String, _ mx: Int, _ unit: Int, _ mode: Int) throws -> String { do {
        if mx < 1 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        if mx > M.maxLen { throw BizError.range(errorCode: MigrateErrorCodes.valueTooLarge) }
        if unit < 0 || unit > 2 || (mode != 0 && mode != 1) { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let rs = cps(t)
        let lens = try rs.map { try M.charLen($0, unit) }
        var total = 0
        var k = 0
        while k < rs.count && total + lens[k] <= mx {
            total += lens[k]
            k += 1
        }
        if k < rs.count && mode == 1 { throw BizError.range("範囲の外です", errorCode: MigrateErrorCodes.textTooLong) }
        return str(rs[..<k])
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_FIT_TEXT, [t, mx, unit, mode])
        }
    }

    public static func pad(_ t: String, _ w: Int, _ fill: String, _ side: Int) throws -> String { do { return try padInner(t, w, fill, side)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_PAD, [t, w, fill, side])
        }
    }

    static func padInner(_ t: String, _ w: Int, _ fill: String, _ side: Int) throws -> String {
        if w < 0 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        if w > M.maxLen { throw BizError.range(errorCode: MigrateErrorCodes.valueTooLarge) }
        if M.runeLen(fill) != 1 || (side != 0 && side != 1) { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        let n = M.runeLen(t)
        if n >= w { return t }
        let padding = String(repeating: fill, count: w - n)
        return side == 0 ? padding + t : t + padding
    }

    public static func substr(_ t: String, _ start: Int, _ ln: Int) throws -> String { do { return try substrInner(t, start, ln)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_SUBSTR, [t, start, ln])
        }
    }

    static func substrInner(_ t: String, _ start: Int, _ ln: Int) throws -> String {
        if start < 1 || ln < 0 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        if start > M.maxLen || ln > M.maxLen { throw BizError.range(errorCode: MigrateErrorCodes.valueTooLarge) }
        let rs = cps(t)
        let a = min(start - 1, rs.count)
        let b = min(a + ln, rs.count)
        return str(rs[a..<b])
    }

    public static func splitPart(_ t: String, _ delim: String, _ idx: Int) throws -> String { do { return try splitPartInner(t, delim, idx)
        } catch let lookError {
            throw lookAt(lookError, MigrateErrorCodes.LOOK_VALUE_SPLIT_PART, [t, delim, idx])
        }
    }

    static func splitPartInner(_ t: String, _ delim: String, _ idx: Int) throws -> String {
        if delim.isEmpty || idx < 1 { throw BizError.invalid("不正な値です", errorCode: MigrateErrorCodes.badArgument) }
        if idx > M.maxLen { throw BizError.range(errorCode: MigrateErrorCodes.valueTooLarge) }
        let parts = cps(t).splitBy(cps(delim))
        return idx - 1 < parts.count ? str(parts[idx - 1]) : ""
    }
}
