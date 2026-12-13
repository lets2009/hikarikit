// 固定小数の桁合わせ（numtext.fixed.*）。

public enum NumtextFixed {
    public static func rescale(_ value: Int, _ fromScale: Int, _ toScale: Int, _ rounding: Int) throws -> Int {
        try Bz.checkRoundMode(rounding)
        try Bz.checkLongArg(value)
        if fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18 {
            throw BizError.invalid("小数点以下の桁数が 0〜18 の外です")
        }
        if value.magnitude >= UInt(NumtextCore.fixedLimit) { throw BizError.range("値が範囲の外です") }
        if toScale >= fromScale {
            return try Bz.muldiv(value, NumtextCore.pow10(toScale - fromScale), 1, rounding, limit: NumtextCore.fixedLimit - 1)
        }
        let v = try Bz.roundDiv(value, NumtextCore.pow10(fromScale - toScale), rounding)
        if v.magnitude >= UInt(NumtextCore.fixedLimit) { throw BizError.range("結果が範囲の外です") }
        return v
    }
}
