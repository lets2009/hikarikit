// 単価・掛け率・値引き・利益率（allocate.price.*）。

public enum AllocatePrice {
    private typealias C = AllocateCore

    public static func lineTotal(_ unitPrice: String, _ quantity: String, _ rounding: Int) throws -> Int { do {
        let mode = try C.checkEnum(rounding, 4)
        let (p, sp) = try C.parseDec(unitPrice, 18, 9)
        let (q, sq) = try C.parseDec(quantity, 18, 9)
        return try C.amountOk(try C.roundDiv(p * q, C.p10(sp + sq), mode))
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_LINE_TOTAL, [unitPrice, quantity, rounding])
        }
    }

    public static func applyRate(_ amount: Int, _ rate: String, _ rounding: Int) throws -> Int { do {
        let mode = try C.checkEnum(rounding, 4)
        try Bz.checkLongArg(amount)
        let (rv, s) = try C.parseDec(rate, 18, 9)
        if rv.sign < 0 { throw BizError.invalid("掛け率が負です", errorCode: AllocateErrorCodes.negativeValue) }
        _ = try C.amountOk(C.bi(amount))
        return try C.amountOk(try C.roundDiv(C.bi(amount) * rv, C.bi(100) * C.p10(s), mode))
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_APPLY_RATE, [amount, rate, rounding])
        }
    }

    public static func discount(_ amount: Int, _ kind: Int, _ value: String, _ rounding: Int) throws -> Int { do {
        _ = try C.checkEnum(kind, 2)
        let mode = try C.checkEnum(rounding, 4)
        try Bz.checkLongArg(amount)
        let (v, s) = try C.parseDec(value, 18, 9)
        if amount < 0 || v.sign < 0 { throw BizError.invalid("金額・値が負です", errorCode: AllocateErrorCodes.negativeValue) }
        var dv = Big.zero
        if kind == 0 {
            if v > C.bi(100) * C.p10(s) { throw BizError.invalid("率が 100 を超えています", errorCode: AllocateErrorCodes.discountRateOver100) }
        } else {
            if s != 0 || v > C.bi(amount) { throw BizError.invalid("値引きの額が不正です", errorCode: AllocateErrorCodes.discountAmountInvalid) }
            dv = v
        }
        _ = try C.amountOk(C.bi(amount))
        if kind == 0 { dv = try C.roundDiv(C.bi(amount) * v, C.bi(100) * C.p10(s), mode) }
        return amount - (dv.asInt ?? 0)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_DISCOUNT, [amount, kind, value, rounding])
        }
    }

    public static func marginToMarkup(_ margin: String, _ scale: Int, _ rounding: Int) throws -> String { do {
        let mode = try C.checkEnum(rounding, 4)
        let (m, s) = try C.parseDec(margin, 18, 9)
        let hundred = C.bi(100) * C.p10(s)
        if scale < 0 || scale > 9 || m >= hundred { throw BizError.invalid("桁数・利益率が不正です", errorCode: AllocateErrorCodes.marginInvalid) }
        let num = C.bi(100) * m * C.p10(scale)
        return try C.fmtDecChecked(try C.roundDiv(num, hundred - m, mode), scale)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_MARGIN_TO_MARKUP, [margin, scale, rounding])
        }
    }

    public static func markupToMargin(_ markup: String, _ scale: Int, _ rounding: Int) throws -> String { do {
        let mode = try C.checkEnum(rounding, 4)
        let (u, s) = try C.parseDec(markup, 18, 9)
        let hundred = C.bi(100) * C.p10(s)
        let den = hundred + u
        if scale < 0 || scale > 9 || den.sign <= 0 { throw BizError.invalid("桁数・値入率が不正です", errorCode: AllocateErrorCodes.markupInvalid) }
        let num = C.bi(100) * u * C.p10(scale)
        return try C.fmtDecChecked(try C.roundDiv(num, den, mode), scale)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_MARKUP_TO_MARGIN, [markup, scale, rounding])
        }
    }

    public static func priceFromCost(_ cost: Int, _ kind: Int, _ percent: String, _ rounding: Int) throws -> Int { do {
        _ = try C.checkEnum(kind, 2)
        let mode = try C.checkEnum(rounding, 4)
        try Bz.checkLongArg(cost)
        let (p, s) = try C.parseDec(percent, 18, 9)
        let one = C.bi(100) * C.p10(s)
        if cost < 0 { throw BizError.invalid("原価が負です", errorCode: AllocateErrorCodes.negativeValue) }
        if kind == 0 && p >= one { throw BizError.invalid("利益率が 100 以上です", errorCode: AllocateErrorCodes.marginInvalid) }
        if kind == 1 && (one + p).sign <= 0 { throw BizError.invalid("値入率が −100 以下です", errorCode: AllocateErrorCodes.markupInvalid) }
        _ = try C.amountOk(C.bi(cost))
        let v = kind == 0 ? try C.roundDiv(C.bi(cost) * one, one - p, mode)
                          : try C.roundDiv(C.bi(cost) * (one + p), one, mode)
        return try C.amountOk(v)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_PRICE_PRICE_FROM_COST, [cost, kind, percent, rounding])
        }
    }
}
