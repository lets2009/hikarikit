// stats.basic: 基本の統計。値の一覧は小数の文字列の配列（空は 0 件）。浮動小数点を使わない。仕様は docs/analytics.md。

public enum Stats {
    private static func modeCounts(_ xs: [Int]) -> [Int: Int] {
        var cnt: [Int: Int] = [:]
        for x in xs { cnt[x, default: 0] += 1 }
        return cnt
    }

    /// 昇順の ys の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)
    private static func quantileRat(_ ys: [Int], _ a: Int, _ b: Int, _ method: Int) -> (Big, Int) {
        let n = ys.count
        func X(_ k: Int) -> Int {
            if k < 1 { return ys[0] }
            if k > n { return ys[n - 1] }
            return ys[k - 1]
        }
        if method == 1 {
            let j = (n * a + b - 1) / b
            return (Big(X(j)), 1)
        }
        if method == 2 {
            let na = n * a
            if na % b == 0 {
                let j = na / b
                return (Big(X(j)) + Big(X(j + 1)), 2)
            }
            return (Big(X((na + b - 1) / b)), 1)
        }
        if method == 3 {
            let H = 2 * n * a - b
            let D2 = 2 * b
            let j = Bz.floorDiv(H, D2)
            let r = Bz.floorMod(H, D2)
            let gamma0 = (r == 0 && Bz.floorMod(j, 2) == 0)
            return (Big(gamma0 ? X(j) : X(j + 1)), 1)
        }
        let na = n * a
        let H: Int
        let Dn: Int
        switch method {
        case 4: (H, Dn) = (na, b)
        case 5: (H, Dn) = (2 * na + b, 2 * b)
        case 6: (H, Dn) = ((n + 1) * a, b)
        case 7: (H, Dn) = ((n - 1) * a + b, b)
        case 8: (H, Dn) = ((3 * n + 1) * a + b, 3 * b)
        default: (H, Dn) = ((8 * n + 2) * a + 3 * b, 8 * b)
        }
        let j = Bz.floorDiv(H, Dn)
        let r = Bz.floorMod(H, Dn)
        return (Big(X(j)) * Big(Dn - r) + Big(X(j + 1)) * Big(r), Dn)
    }

    /// 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)
    private static func parseP(_ p: String) throws -> (Int, Int) {
        let (m, s) = try Bz.parseDec(p)
        let den = try Bz.pow10(s)
        if s > 4 || m < 0 || m > den { throw BizError.invalid("位置は 0〜1（小数点以下 4 桁まで）です", errorCode: StatsErrorCodes.badQuantilePosition) }
        return (m, den)
    }

    private static func needMethod(_ m: Int) throws -> Int {
        if m < 1 || m > 9 { throw BizError.invalid("方法は 1〜9 です", errorCode: ComErrorCodes.badEnum) }
        return m
    }

    private static func needFlag(_ v: Int) throws -> Int {
        if v < 0 || v > 1 { throw BizError.invalid("0 か 1 です", errorCode: ComErrorCodes.badEnum) }
        return v
    }

    /// n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)
    static func ss(_ xs: [Int]) -> (Big, Big) {
        let n = xs.count
        var t = Big.zero
        var q = Big.zero
        for x in xs {
            let r = Big(x - xs[0])
            t = t + r
            q = q + r * r
        }
        return (Big(n) * q - t * t, t)
    }

    private static func varDen(_ n: Int, _ kind: Int) -> Big {
        kind == 0 ? Big(n) * Big(n) : Big(n) * Big(n - 1)
    }

    static func bsum(_ xs: [Int]) -> Big {
        var t = Big.zero
        for x in xs { t = t + Big(x) }
        return t
    }

    public static func count(_ values: [String]) throws -> Int { do {
        let (xs, _) = try Bz.parseDlist(values)
        return xs.count
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_COUNT, [values])
        }
    }

    public static func sum(_ values: [String]) throws -> String { do {
        let (xs, S) = try Bz.parseDlist(values)
        return try Bz.fmtAns(bsum(xs), S)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_SUM, [values])
        }
    }

    public static func min(_ values: [String]) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        guard let v = xs.min() else { return nil }
        return Bz.fmtDec(v, S)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MIN, [values])
        }
    }

    public static func max(_ values: [String]) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        guard let v = xs.max() else { return nil }
        return Bz.fmtDec(v, S)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MAX, [values])
        }
    }

    public static func range(_ values: [String]) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        guard let lo = xs.min(), let hi = xs.max() else { return nil }
        return Bz.fmtDec(hi - lo, S)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_RANGE, [values])
        }
    }

    public static func mean(_ values: [String], _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return nil }
        return Bz.fmtDec(try Bz.scaledDiv(bsum(xs), Big(xs.count), S, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MEAN, [values, digits, mode])
        }
    }

    public static func median(_ values: [String], _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return nil }
        let ys = xs.sorted()
        let n = ys.count
        if n % 2 == 1 {
            return Bz.fmtDec(try Bz.scaledDiv(Big(ys[n / 2]), Big(1), S, d, m), d)
        }
        return Bz.fmtDec(try Bz.scaledDiv(Big(ys[n / 2 - 1] + ys[n / 2]), Big(2), S, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MEDIAN, [values, digits, mode])
        }
    }

    public static func mode(_ values: [String], _ tie: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let t = try needFlag(tie)
        if xs.isEmpty { return nil }
        let cnt = modeCounts(xs)
        let mx = cnt.values.max()!
        if mx == 1 { return nil }
        let cands = cnt.filter { $0.value == mx }.map { $0.key }.sorted()
        return Bz.fmtDec(t == 0 ? cands[0] : cands[cands.count - 1], S)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MODE, [values, tie])
        }
    }

    public static func modes(_ values: [String]) throws -> [String]? { do {
        let (xs, S) = try Bz.parseDlist(values)
        if xs.isEmpty { return nil }
        let cnt = modeCounts(xs)
        let mx = cnt.values.max()!
        if mx == 1 { return nil }
        return cnt.filter { $0.value == mx }.map { $0.key }.sorted().map { Bz.fmtDec($0, S) }
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_MODES, [values])
        }
    }

    public static func quantile(_ values: [String], _ p: String, _ method: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let (num, den) = try parseP(p)
        let meth = try needMethod(method)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return nil }
        let (n_, dn) = quantileRat(xs.sorted(), num, den, meth)
        return Bz.fmtDec(try Bz.scaledDiv(n_, Big(dn), S, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_QUANTILE, [values, p, method, digits, mode])
        }
    }

    public static func iqr(_ values: [String], _ method: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let meth = try needMethod(method)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.isEmpty { return nil }
        let ys = xs.sorted()
        let (n1, d1) = quantileRat(ys, 1, 4, meth)
        let (n3, d3) = quantileRat(ys, 3, 4, meth)
        let num = n3 * Big(d1) - n1 * Big(d3)
        return Bz.fmtDec(try Bz.scaledDiv(num, Big(d1) * Big(d3), S, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_IQR, [values, method, digits, mode])
        }
    }

    public static func variance(_ values: [String], _ kind: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let k = try needFlag(kind)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let n = xs.count
        if n == 0 || (k == 1 && n < 2) { return nil }
        let (w, _) = ss(xs)
        return Bz.fmtDec(try Bz.scaledDiv(w, varDen(n, k), 2 * S, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_VARIANCE, [values, kind, digits, mode])
        }
    }

    public static func stddev(_ values: [String], _ kind: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, S) = try Bz.parseDlist(values)
        let k = try needFlag(kind)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        let n = xs.count
        if n == 0 || (k == 1 && n < 2) { return nil }
        let (w, _) = ss(xs)
        return Bz.fmtDec(try Bz.sqrtRatioRound(w, varDen(n, k) * Big(try Bz.pow10(2 * S)), d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_STDDEV, [values, kind, digits, mode])
        }
    }

    public static func covariance(_ xs_: [String], _ ys_: [String], _ kind: Int, _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, sx) = try Bz.parseDlist(xs_)
        let (ys, sy) = try Bz.parseDlist(ys_)
        let k = try needFlag(kind)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.count != ys.count { throw BizError.invalid("件数が違います", errorCode: StatsErrorCodes.countMismatch) }
        let n = xs.count
        if n == 0 || (k == 1 && n < 2) { return nil }
        var tx = Big.zero
        var ty = Big.zero
        var q = Big.zero
        for i in 0..<n {
            let rx = Big(xs[i] - xs[0])
            let ry = Big(ys[i] - ys[0])
            tx = tx + rx
            ty = ty + ry
            q = q + rx * ry
        }
        return Bz.fmtDec(try Bz.scaledDiv(Big(n) * q - tx * ty, varDen(n, k), sx + sy, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_COVARIANCE, [xs_, ys_, kind, digits, mode])
        }
    }

    public static func weightedMean(_ values: [String], _ weights: [String], _ digits: Int, _ mode: Int) throws -> String? { do {
        let (xs, sx) = try Bz.parseDlist(values)
        let (ws, _) = try Bz.parseDlist(weights)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if xs.count != ws.count { throw BizError.invalid("件数が違います", errorCode: StatsErrorCodes.countMismatch) }
        if ws.contains(where: { $0 < 0 }) { throw BizError.invalid("重みが負です", errorCode: StatsErrorCodes.negativeWeight) }
        if xs.isEmpty { return nil }
        var num = Big.zero
        for i in 0..<xs.count { num = num + Big(xs[i]) * Big(ws[i]) }
        let tw = bsum(ws)
        if tw.isZero { return nil }
        return Bz.fmtDec(try Bz.scaledDiv(num, tw, sx, d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_WEIGHTED_MEAN, [values, weights, digits, mode])
        }
    }

    public static func sqrt(_ value: String, _ digits: Int, _ mode: Int) throws -> String { do {
        let (mm, s) = try Bz.parseDec(value)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if mm < 0 { throw BizError.invalid("負の値の平方根です", errorCode: BizcoreErrorCodes.negativeSqrt) }
        return Bz.fmtDec(try Bz.sqrtRatioRound(Big(mm), Big(try Bz.pow10(s)), d, m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_SQRT, [value, digits, mode])
        }
    }

    public static func round(_ value: String, _ digits: Int, _ mode: Int) throws -> String { do {
        let (mm, s) = try Bz.parseDec(value)
        let d = try Bz.pDigits(digits)
        let m = try Bz.pMode(mode)
        if d >= s {
            return Bz.fmtDec(try Bz.ck(Big(mm) * Big(try Bz.pow10(d - s))), d)
        }
        return Bz.fmtDec(try Bz.roundDiv(mm, try Bz.pow10(s - d), m), d)
        } catch let lookError {
            throw lookAt(lookError, StatsErrorCodes.LOOK_BASIC_ROUND, [value, digits, mode])
        }
    }
}
