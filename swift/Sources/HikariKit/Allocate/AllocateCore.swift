// 按分・単価（allocate）の共通の部品（内部用）。多倍長（Big）で計算し、答えが範囲に入るときだけ返す。

enum AllocateCore {
    static let amountLimit = Big(1_000_000_000_000_000)
    static let fixedLimit = Big(1_000_000_000_000_000_000)
    static let listMax = 1000
    static let qtyScale = 3

    static func bi(_ v: Int) -> Big { Big(v) }
    static func p10(_ k: Int) -> Big { Big.pow10(k) }

    static func checkEnum(_ v: Int, _ n: Int) throws -> Int {
        if v < 0 || v >= n { throw BizError.invalid("番号が不正です", errorCode: ComErrorCodes.badEnum) }
        return v
    }

    static func checkLongs(_ xs: [Int]) throws {
        for x in xs { try Bz.checkLongArg(x) }
    }

    static func needItems(_ n: Int) throws {
        if n > listMax { throw BizError.range("件数が多すぎます（1000 件まで）", errorCode: BizcoreErrorCodes.tooManyItems) }
    }

    static func parseDec(_ s: String, _ maxDigits: Int, _ maxFrac: Int) throws -> (Big, Int) {
        // 形の検査（!INVALID）→ 桁数の検査（!RANGE）→ 値の計算の順。桁数を超えるものは計算しない
        guard let (_, ip, fp) = Bz.splitDecimal(s) else { throw BizError.invalid(at: nil, "小数ではありません", errorCode: BizcoreErrorCodes.notDecimal) }
        var digits = s.utf8.count
        if s.utf8.first == 0x2D { digits -= 1 }
        if s.utf8.contains(0x2E) { digits -= 1 }
        if fp.count > maxFrac || digits > maxDigits { throw BizError.range("桁数が多すぎます", errorCode: BizcoreErrorCodes.decimalTooLong) }
        _ = ip
        let (v, frac) = try Bz.parseDecimalParts(s)
        return (v, frac)
    }

    static func parseDecList(_ items: [String], _ maxDigits: Int, _ maxFrac: Int) throws -> [(Big, Int)] {
        try needItems(items.count)
        return try items.map { try parseDec($0, maxDigits, maxFrac) }
    }

    static func amountOk(_ a: Big) throws -> Int {
        if a.abs >= amountLimit { throw BizError.range("金額が範囲の外です", errorCode: AllocateErrorCodes.amountOutOfRange) }
        return a.asInt ?? 0
    }

    static func fmtDecChecked(_ u: Big, _ scale: Int) throws -> String {
        if u.abs >= fixedLimit { throw BizError.range("結果が範囲の外です", errorCode: AllocateErrorCodes.resultOutOfRange) }
        return Bz.formatDecimalBig(u, scale: scale)
    }

    static func roundDiv(_ n: Big, _ d: Big, _ mode: Int) throws -> Big { try Bz.bigRoundDiv(n, d, mode) }

    static func sumBig(_ xs: [Int]) -> Big { xs.reduce(Big.zero) { $0 + Big($1) } }
}
