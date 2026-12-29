/// 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
///
/// 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は `HikariKitMoneyError`。
public enum ConsumptionTax {

    /// 扱う金額の絶対値の上限（この値未満）
    public static let limit = 1_000_000_000_000_000

    /// numerator / denominator を端数処理して整数にする（denominator は正）
    public static func round(_ numerator: Int, _ denominator: Int, _ mode: Rounding) throws -> Int { do {
        if denominator <= 0 {
            throw HikariKitMoneyError("割る数は正にしてください", errorCode: MoneyErrorCodes.denominatorNotPositive)
        }
        if numerator == Int.min {
            throw HikariKitMoneyError("範囲外です", errorCode: ComErrorCodes.int64Min)
        }
        let a = numerator < 0 ? -numerator : numerator
        let q = a / denominator
        let r = a % denominator
        let up: Bool
        switch mode {
        case .down:
            up = false
        case .up:
            up = r > 0
        case .halfUp:
            up = r >= denominator - r // 2r >= d（桁あふれしない書き方）
        case .halfEven:
            up = r > denominator - r || (r == denominator - r && q % 2 == 1)
        }
        let v = up ? q + 1 : q
        return numerator < 0 ? -v : v
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_ROUND, [numerator, denominator, mode])
        }
    }

    /// 税抜金額の消費税（外税）。税込は net ＋ 戻り値
    public static func taxOfNet(_ net: Int, _ rate: Int, _ mode: Rounding) throws -> Int { do {
        try checkAmount(net)
        try checkRate(rate)
        return try round(net * rate, 100, mode)
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_TAX_OF_NET, [net, rate, mode])
        }
    }

    /// 税抜 → 税込
    public static func grossOfNet(_ net: Int, _ rate: Int, _ mode: Rounding) throws -> Int { do {
        return net + (try taxOfNet(net, rate, mode))
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_GROSS_OF_NET, [net, rate, mode])
        }
    }

    /// 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
    public static func taxInGross(_ gross: Int, _ rate: Int, _ mode: Rounding) throws -> Int { do {
        try checkAmount(gross)
        try checkRate(rate)
        return try round(gross * rate, 100 + rate, mode)
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_TAX_IN_GROSS, [gross, rate, mode])
        }
    }

    /// 税込 → 税抜
    public static func netOfGross(_ gross: Int, _ rate: Int, _ mode: Rounding) throws -> Int { do {
        return gross - (try taxInGross(gross, rate, mode))
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_NET_OF_GROSS, [gross, rate, mode])
        }
    }

    // ---- インボイス ------------------------------------------------------

    /// 明細 1 行（税率と金額）
    public struct Line {
        public let rate: Int
        public let amount: Int

        public init(rate: Int, amount: Int) {
            self.rate = rate
            self.amount = amount
        }
    }

    /// 税率ごとの合計
    public struct RateTotal: Equatable {
        public let rate: Int
        /// 税抜の合計
        public let net: Int
        /// 消費税
        public let tax: Int
        /// 税込の合計
        public let gross: Int
    }

    /// インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
    /// - Parameters:
    ///   - lines: 明細（税率と金額）
    ///   - inclusive: true なら明細の金額は税込、false なら税抜
    /// - Returns: 税率の大きい順の合計（10% → 8% → …）
    public static func invoice(_ lines: [Line], inclusive: Bool, _ mode: Rounding) throws -> [RateTotal] { do {
        var totals: [Int: Int] = [:]
        for l in lines {
            try checkAmount(l.amount)
            try checkRate(l.rate)
            let (sum, overflow) = (totals[l.rate] ?? 0).addingReportingOverflow(l.amount)
            if overflow {
                throw HikariKitMoneyError("合計が範囲外です")
            }
            totals[l.rate] = sum
        }
        var out: [RateTotal] = []
        for rate in totals.keys.sorted(by: >) {
            let t = totals[rate]!
            if inclusive {
                let tax = try taxInGross(t, rate, mode)
                out.append(RateTotal(rate: rate, net: t - tax, tax: tax, gross: t))
            } else {
                let tax = try taxOfNet(t, rate, mode)
                out.append(RateTotal(rate: rate, net: t, tax: tax, gross: t + tax))
            }
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_TAX_INVOICE, [lines, inclusive, mode])
        }
    }

    static func checkAmount(_ a: Int) throws {
        if a <= -limit || a >= limit {
            throw HikariKitMoneyError("金額が範囲外です（絶対値 1,000 兆円未満）", errorCode: MoneyErrorCodes.amountOutOfRange)
        }
    }

    static func checkRate(_ rate: Int) throws {
        if rate < 0 || rate > 100 {
            throw HikariKitMoneyError("税率が範囲外です（0〜100）", errorCode: MoneyErrorCodes.rateOutOfRange)
        }
    }
}
