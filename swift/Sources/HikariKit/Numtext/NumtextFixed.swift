// 固定小数の桁合わせ（numtext.fixed.*）。

public enum NumtextFixed {
    public static func rescale(_ value: Int, _ fromScale: Int, _ toScale: Int, _ rounding: Int) throws -> Int { do {
        try Bz.checkRoundMode(rounding)
        try Bz.checkLongArg(value)
        if fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18 {
            throw BizError.invalid("小数点以下の桁数が 0〜18 の外です", errorCode: NumtextErrorCodes.scaleOutOfRange)
        }
        if value.magnitude >= UInt(NumtextCore.fixedLimit) { throw BizError.range("値が範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        if toScale >= fromScale {
            return try Bz.muldiv(value, NumtextCore.pow10(toScale - fromScale), 1, rounding, limit: NumtextCore.fixedLimit - 1, rangeCode: NumtextErrorCodes.valueOutOfRange)
        }
        let v = try Bz.roundDiv(value, NumtextCore.pow10(fromScale - toScale), rounding)
        if v.magnitude >= UInt(NumtextCore.fixedLimit) { throw BizError.range("結果が範囲の外です", errorCode: NumtextErrorCodes.valueOutOfRange) }
        return v
        } catch let lookError {
            throw lookAt(lookError, NumtextErrorCodes.LOOK_FIXED_RESCALE, [value, fromScale, toScale, rounding])
        }
    }
}
