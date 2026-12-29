// 按分（allocate.split.*）。

public enum Split {
    private typealias C = AllocateCore
    /// 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整
    private static let remainderModes = 4

    /// 余りの大きい順（同じなら前の行が先）に並べる
    private static func orderByRemainder(_ idx: [Int], _ rems: [Big]) -> [Int] {
        idx.sorted { a, b in rems[a] != rems[b] ? rems[a] > rems[b] : a < b }
    }

    private static func splitAbs(_ total: Int, _ w: [Int], _ mode: Int) throws -> [Int] {
        let s = w.reduce(0, +)
        let n = w.count
        let pos = (0..<n).filter { w[$0] > 0 }
        var shares = [Int](repeating: 0, count: n)
        if mode == 3 {
            var sum = 0
            for (i, x) in w.enumerated() {
                shares[i] = try Bz.muldiv(total, x, s, 1)
                sum += shares[i]
            }
            let last = pos[pos.count - 1]
            shares[last] += total - sum
            if shares[last] < 0 { throw BizError.range("調整した値が負になります", errorCode: AllocateErrorCodes.adjustedNegative) }
            return shares
        }
        var rems = [Big](repeating: .zero, count: n)
        var sum = 0
        for (i, x) in w.enumerated() {
            let (q, r) = (Big(total) * Big(x)).quoRem(Big(s))
            shares[i] = q.asInt ?? 0
            rems[i] = r
            sum += shares[i]
        }
        let rem = total - sum
        switch mode {
        case 0:
            let order = orderByRemainder(pos, rems)
            var k = 0
            while k < rem && k < order.count {
                shares[order[k]] += 1
                k += 1
            }
        case 1: shares[pos[0]] += rem
        default: shares[pos[pos.count - 1]] += rem
        }
        return shares
    }

    private static func byRatioInner(_ total: Int, _ weights: [Int], _ mode: Int) throws -> [Int] {
        let sumW = C.sumBig(weights)
        if weights.isEmpty || weights.contains(where: { $0 < 0 }) || sumW.isZero { throw BizError.invalid("重みが不正です", errorCode: AllocateErrorCodes.weightsInvalid) }
        _ = try C.amountOk(C.bi(total))
        if sumW >= C.amountLimit { throw BizError.range("重みの合計が範囲の外です", errorCode: AllocateErrorCodes.sumOutOfRange) }
        var sh = try splitAbs(total < 0 ? -total : total, weights, mode)
        if total < 0 { sh = sh.map { -$0 } }
        return sh
    }

    public static func byRatio(_ total: Int, _ weights: [Int], _ remainder: Int) throws -> [Int] { do {
        let mode = try C.checkEnum(remainder, remainderModes)
        try C.checkLongs([total])
        try C.checkLongs(weights)
        try C.needItems(weights.count)
        return try byRatioInner(total, weights, mode)
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_SPLIT_BY_RATIO, [total, weights, remainder])
        }
    }

    public static func equal(_ total: Int, _ n: Int, _ remainder: Int) throws -> [Int] { do {
        let mode = try C.checkEnum(remainder, 4)
        try C.checkLongs([total])
        if n < 1 { throw BizError.invalid("人数が 1 未満です", errorCode: AllocateErrorCodes.peopleLessThan1) }
        _ = try C.amountOk(C.bi(total))
        if n > 1000 { throw BizError.range("人数が多すぎます", errorCode: AllocateErrorCodes.peopleTooMany) }
        let a = total < 0 ? -total : total
        let q = a / n
        let rm = a % n
        var out = [Int](repeating: q, count: n)
        switch mode {
        case 0: for i in 0..<rm { out[i] += 1 }
        case 1: for i in 0..<rm { out[n - 1 - i] += 1 }
        case 2: out[0] += rm
        default: out[n - 1] += rm
        }
        if total < 0 { out = out.map { -$0 } }
        return out
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_SPLIT_EQUAL, [total, n, remainder])
        }
    }

    /// 値引きの配分（行ごとの値引き額）。tsuhan が使う
    public static func discountShares(_ amounts: [Int], _ discount: Int, _ remainder: Int) throws -> [Int] {
        let mode = try C.checkEnum(remainder, remainderModes)
        try C.checkLongs(amounts)
        try C.checkLongs([discount])
        if amounts.isEmpty || amounts.contains(where: { $0 < 0 }) || discount < 0 || C.bi(discount) > C.sumBig(amounts) {
            throw BizError.invalid("明細・値引きが不正です", errorCode: AllocateErrorCodes.linesDiscountInvalid)
        }
        return try discountSharesInner(amounts, discount, mode)
    }

    public static func discount(_ amounts: [Int], _ discount: Int, _ remainder: Int) throws -> [Int] { do {
        let mode = try C.checkEnum(remainder, remainderModes)
        try C.checkLongs(amounts)
        try C.checkLongs([discount])
        try C.needItems(amounts.count)
        let total = C.sumBig(amounts)
        if amounts.isEmpty || amounts.contains(where: { $0 < 0 }) || discount < 0 || C.bi(discount) > total {
            throw BizError.invalid("明細・値引きが不正です", errorCode: AllocateErrorCodes.linesDiscountInvalid)
        }
        if discount == 0 { return amounts }
        _ = try C.amountOk(C.bi(discount))
        if total >= C.amountLimit { throw BizError.range("明細の合計が範囲の外です", errorCode: AllocateErrorCodes.sumOutOfRange) }
        let sh = try discountSharesInner(amounts, discount, mode)
        return zip(amounts, sh).map { $0 - $1 }
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_SPLIT_DISCOUNT, [amounts, discount, remainder])
        }
    }

    public static func taxToLines(_ nets: [Int], _ rate: Int, _ rounding: Int, _ remainder: Int) throws -> [[String]] { do {
        _ = try C.checkEnum(rounding, 4)
        let remMode = try C.checkEnum(remainder, remainderModes)
        try C.checkLongs(nets)
        try C.needItems(nets.count)
        if nets.isEmpty || nets.contains(where: { $0 < 0 }) || rate < 0 || rate > 100 {
            throw BizError.invalid("明細・税率が不正です", errorCode: AllocateErrorCodes.linesTaxInvalid)
        }
        let total = C.sumBig(nets)
        let totalI = try C.amountOk(total)
        guard let mode = Rounding(rawValue: rounding) else { throw BizError.invalid("端数処理の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let tx: Int
        do { tx = try ConsumptionTax.taxOfNet(totalI, rate, mode) } catch { throw BizError.invalid("税の計算ができません", errorCode: (error as? HikariKitMoneyError)?.errorCode) }
        let sh = total.sign > 0 ? try byRatioInner(tx, nets, remMode) : [Int](repeating: 0, count: nets.count)
        return zip(nets, sh).map { [String($0), String($1), String($0 + $1)] }
        } catch let lookError {
            throw lookAt(lookError, AllocateErrorCodes.LOOK_SPLIT_TAX_TO_LINES, [nets, rate, rounding, remainder])
        }
    }

    private static func discountSharesInner(_ amounts: [Int], _ disc: Int, _ mode: Int) throws -> [Int] {
        let n = amounts.count
        let total = C.sumBig(amounts)
        var sh = [Int](repeating: 0, count: n)
        if disc == 0 || total.isZero { return sh }
        let d = Big(disc)
        if mode == 3 {
            var sum = Big.zero
            for (i, a) in amounts.enumerated() {
                let v = try C.roundDiv(d * Big(a), total, 1)
                sh[i] = v.asInt ?? 0
                sum = sum + v
            }
            var carry = d - sum
            var i = n - 1
            while i >= 0 {
                let v = Big(sh[i]) + carry
                var c = v
                if c.sign < 0 { c = .zero }
                if c > Big(amounts[i]) { c = Big(amounts[i]) }
                sh[i] = c.asInt ?? 0
                carry = v - c
                i -= 1
            }
            return sh
        }
        var rems: [Big] = []
        var sum = Big.zero
        for (i, a) in amounts.enumerated() {
            let (q, r) = (d * Big(a)).quoRem(total)
            sh[i] = q.asInt ?? 0
            rems.append(r)
            sum = sum + q
        }
        var rem = (d - sum).asInt ?? 0
        if mode == 0 {
            let order = orderByRemainder((0..<n).filter { amounts[$0] > 0 }, rems)
            var k = 0
            while k < rem && k < order.count {
                sh[order[k]] += 1
                k += 1
            }
            return sh
        }
        for j in 0..<n {
            let i = mode == 1 ? j : n - 1 - j
            let take = min(amounts[i] - sh[i], rem)
            sh[i] += take
            rem -= take
        }
        return sh
    }
}
