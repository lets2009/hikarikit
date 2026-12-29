// 加重平均・移動平均・総平均（allocate.average.*）。

public enum AllocateAverage {
    private typealias C = AllocateCore

    private struct StockRow {
        var isIn: Bool
        var q: Big
        var a: Big
    }

    private static func qtyOf(_ cell: String) throws -> Big {
        let (q, s) = try C.parseDec(cell, 18, 9)
        if s > C.qtyScale { throw BizError.invalid("数量は小数点以下 3 桁までです", errorCode: AllocateErrorCodes.qtyTooManyDecimals) }
        let r = q * C.p10(C.qtyScale - s)
        if r.sign < 0 { throw BizError.invalid("数量が負です", errorCode: AllocateErrorCodes.negativeValue) }
        return r
    }

    private static func amtOf(_ cell: String) throws -> Big {
        let (a, s) = try C.parseDec(cell, 18, 9)
        if s != 0 || a.sign < 0 { throw BizError.invalid("金額は 0 以上の整数です", errorCode: AllocateErrorCodes.amountNotNonnegInteger) }
        return a
    }

    private static func rowsOf(_ rows: [[String]], onlyIn: Bool) throws -> [StockRow] {
        if rows.isEmpty { throw BizError.invalid("表が空です", errorCode: AllocateErrorCodes.tableEmpty) }
        var out: [StockRow] = []
        for r in rows {
            if r.count == 3 && same(r[0], "I") {
                let q = try qtyOf(r[1])
                let a = try amtOf(r[2])
                if q.sign <= 0 { throw BizError.invalid("数量が 0 以下です", errorCode: AllocateErrorCodes.qtyNotPositive) }
                out.append(StockRow(isIn: true, q: q, a: a))
            } else if r.count == 2 && same(r[0], "O") && !onlyIn {
                let q = try qtyOf(r[1])
                if q.sign <= 0 { throw BizError.invalid("数量が 0 以下です", errorCode: AllocateErrorCodes.qtyNotPositive) }
                out.append(StockRow(isIn: false, q: q, a: .zero))
            } else {
                throw BizError.invalid("受払の行の形が不正です", errorCode: AllocateErrorCodes.badLedgerRow)
            }
        }
        return out
    }

    private static func unitPrice(_ a: Big, _ q: Big, _ ps: Int, _ mode: Int) throws -> Big {
        try C.roundDiv(a * C.p10(ps + C.qtyScale), q, mode)   // q は 0 より大きい（入庫の数量は 1 件ずつ検査済み）
    }

    private static func payOut(_ qOut: Big, _ qAll: Big, _ aAll: Big, _ price: Big, _ ps: Int, _ mode: Int) throws -> Big {
        if qOut == qAll { return aAll }
        let v = try C.roundDiv(qOut * price, C.p10(ps + C.qtyScale), mode)
        return aAll < v ? aAll : v
    }

    public static func weighted(_ prices: [String], _ quantities: [String], _ scale: Int, _ rounding: Int) throws -> String { do {
        let mode = try C.checkEnum(rounding, 4)
        let pr = try C.parseDecList(prices, 12, 6)
        let qs = try C.parseDecList(quantities, 12, 6)
        if pr.isEmpty || pr.count != qs.count || scale < 0 || scale > 6 { throw BizError.invalid("件数・桁数が不正です", errorCode: AllocateErrorCodes.weightedArgsInvalid) }
        if pr.contains(where: { $0.0.sign < 0 }) || qs.contains(where: { $0.0.sign < 0 }) {
            throw BizError.invalid("負の単価・数量です", errorCode: AllocateErrorCodes.negativeValue)
        }
        let sp = pr.map { $0.1 }.max() ?? 0
        let sq = qs.map { $0.1 }.max() ?? 0
        var sumQ = Big.zero
        var num = Big.zero
        for i in 0..<pr.count {
            let p = pr[i].0 * C.p10(sp - pr[i].1)
            let q = qs[i].0 * C.p10(sq - qs[i].1)
            sumQ = sumQ + q
            num = num + p * q
        }
        if sumQ.isZero { throw BizError.invalid("数量の合計が 0 です", errorCode: AllocateErrorCodes.qtyTotalZero) }
        return try C.fmtDecChecked(try C.roundDiv(num * C.p10(scale), sumQ * C.p10(sp), mode), scale)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_AVERAGE_WEIGHTED, [prices, quantities, scale, rounding])
        }
    }

    public static func moving(_ rows: [[String]], _ priceScale: Int, _ rounding: Int) throws -> [[String]] { do {
        let mode = try C.checkEnum(rounding, 4)
        try C.needItems(rows.count)
        if priceScale < 0 || priceScale > 6 { throw BizError.invalid("平均単価の桁数が不正です", errorCode: AllocateErrorCodes.priceScaleOutOfRange) }
        let ps = priceScale
        let rs = try rowsOf(rows, onlyIn: false)
        var qAll = Big.zero, aAll = Big.zero, price = Big.zero
        var out: [[String]] = []
        for x in rs {
            var pay = Big.zero
            if x.isIn {
                qAll = qAll + x.q
                aAll = aAll + x.a
                price = try unitPrice(aAll, qAll, ps, mode)
            } else {
                if x.q > qAll { throw BizError.invalid("在庫より多い払出です", errorCode: AllocateErrorCodes.issueMoreThanStock) }
                pay = try payOut(x.q, qAll, aAll, price, ps, mode)
                qAll = qAll - x.q
                aAll = aAll - pay
                if qAll.isZero { price = .zero }
            }
            if qAll >= C.amountLimit || aAll >= C.amountLimit || price >= C.fixedLimit {
                throw BizError.range("在庫が範囲の外です", errorCode: AllocateErrorCodes.stockOutOfRange)
            }
            out.append([Bz.formatDecimalBig(qAll, scale: C.qtyScale), aAll.description,
                        Bz.formatDecimalBig(price, scale: ps), pay.description])
        }
        return out
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_AVERAGE_MOVING, [rows, priceScale, rounding])
        }
    }

    public static func total(_ rows: [[String]], _ issueQty: String, _ priceScale: Int, _ rounding: Int) throws -> [String] { do {
        let mode = try C.checkEnum(rounding, 4)
        try C.needItems(rows.count)
        let (iq0, isc) = try C.parseDec(issueQty, 18, 9)
        if priceScale < 0 || priceScale > 6 { throw BizError.invalid("平均単価の桁数が不正です", errorCode: AllocateErrorCodes.priceScaleOutOfRange) }
        let ps = priceScale
        let rs = try rowsOf(rows, onlyIn: true)
        if isc > C.qtyScale || iq0.sign < 0 { throw BizError.invalid("払出数量が不正です", errorCode: AllocateErrorCodes.issueQtyInvalid) }
        let iq = iq0 * C.p10(C.qtyScale - isc)
        var qAll = Big.zero, aAll = Big.zero
        for x in rs {
            qAll = qAll + x.q
            aAll = aAll + x.a
        }
        if iq > qAll { throw BizError.invalid("払出数量が在庫より多いです", errorCode: AllocateErrorCodes.issueMoreThanStock) }
        if qAll >= C.amountLimit || aAll >= C.amountLimit { throw BizError.range("在庫が範囲の外です", errorCode: AllocateErrorCodes.stockOutOfRange) }
        let price = try unitPrice(aAll, qAll, ps, mode)
        var pay = Big.zero
        if iq.sign > 0 { pay = try payOut(iq, qAll, aAll, price, ps, mode) }
        return [try C.fmtDecChecked(price, ps), pay.description,
                Bz.formatDecimalBig(qAll - iq, scale: C.qtyScale), (aAll - pay).description]
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_AVERAGE_TOTAL, [rows, issueQty, priceScale, rounding])
        }
    }
}
