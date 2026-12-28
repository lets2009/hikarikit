// 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
//
// 端数処理の番号（どのモジュールも同じ）: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・
// 3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。**負の数は 0 を中心に対称**（絶対値で処理して符号を戻す）。
//
// muldiv は a×b÷c を端数処理した整数。途中の積（最大で約 10^36）は 128 ビット（multipliedFullWidth）で計算し、
// 答えが 64 ビット（とその関数の範囲）に入るなら答えを返す。入らなければ !RANGE。

/// 拡充の新しいモジュールの共通の部品の入れ物
public enum Bz {
    public static let roundDown = 0
    public static let halfUp = 1
    public static let roundUp = 2
    public static let halfEven = 3
    public static let halfDown = 4

    public static let int64Max = Int.max

    /// 空でなく ASCII の 0〜9 だけか
    static func isAsciiDigits<S: Sequence>(_ s: S) -> Bool where S.Element == UInt8 {
        var any = false
        for b in s {
            if b < 0x30 || b > 0x39 { return false }
            any = true
        }
        return any
    }

    /// x が ±(2^63−1) に入れば Int にして返す。入らなければ !RANGE
    public static func checkBig(_ x: Big) throws -> Int {
        guard let v = x.asInt, v != Int.min else { throw BizError.range("64 ビットの整数に入りません", errorCode: BizcoreErrorCodes.int64Overflow) }
        return v
    }

    /// long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1）
    @discardableResult
    public static func checkLongArg(_ x: Int) throws -> Int {
        if x == Int.min { throw BizError.invalid("64 ビットの最小値は受けません", errorCode: ComErrorCodes.int64Min) }
        return x
    }

    /// 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID
    @discardableResult
    public static func checkRoundMode(_ mode: Int, allowHalfDown: Bool = false) throws -> Int {
        if mode < 0 || mode > (allowHalfDown ? 4 : 3) { throw BizError.invalid("端数処理の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        return mode
    }

    static func validMode(_ m: Int) -> Bool { m >= 0 && m <= 4 }

    /// 商 q・余り r（0 < r < d）のとき、絶対値を 1 足すか
    private static func rounds(_ q: UInt64, _ r: UInt64, _ d: UInt64, _ mode: Int) -> Bool {
        if mode == roundDown { return false }
        if mode == roundUp { return true }
        let other = d - r
        if r != other { return r > other }
        if mode == halfUp { return true }
        if mode == halfEven { return q % 2 == 1 }
        return false
    }

    private static func signed(_ v: UInt64, _ neg: Bool, rangeCode: String = BizcoreErrorCodes.answerOutOfRange) throws -> Int {
        if v > UInt64(Int.max) { throw BizError.range("答えが範囲に入りません", errorCode: rangeCode) }
        return neg ? -Int(v) : Int(v)
    }

    /// n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。入らなければ !RANGE
    public static func roundDiv(_ n: Int, _ d: Int, _ mode: Int) throws -> Int {
        if d <= 0 { throw BizError.invalid("割る数が 0 以下です", errorCode: BizcoreErrorCodes.badDivisor) }
        if !validMode(mode) { throw BizError.invalid("端数処理の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let a = UInt64(n.magnitude)
        let dd = UInt64(d)
        var q = a / dd
        let r = a % dd
        if r != 0 && rounds(q, r, dd, mode) { q += 1 }
        return try signed(q, n < 0)
    }

    /// a × b ÷ c（c > 0）を端数処理した整数。答えが 64 ビット（±(2^63−1)）に入れば返す。入らなければ !RANGE
    public static func muldiv(_ a: Int, _ b: Int, _ c: Int, _ mode: Int) throws -> Int {
        try muldiv(a, b, c, mode, limit: Int.max)
    }

    /// muldiv で、答えの絶対値が limit を超えたら !RANGE
    public static func muldiv(_ a: Int, _ b: Int, _ c: Int, _ mode: Int, limit: Int, rangeCode: String = BizcoreErrorCodes.answerOutOfRange) throws -> Int {
        if c <= 0 { throw BizError.invalid("割る数が 0 以下です", errorCode: BizcoreErrorCodes.badDivisor) }
        if !validMode(mode) { throw BizError.invalid("端数処理の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        let (hi, lo) = UInt64(a.magnitude).multipliedFullWidth(by: UInt64(b.magnitude))
        let cc = UInt64(c)
        if hi >= cc { throw BizError.range("答えが範囲に入りません", errorCode: rangeCode) }
        var (q, r) = cc.dividingFullWidth((hi, lo))
        if r != 0 && rounds(q, r, cc, mode) {
            let (q2, ov) = q.addingReportingOverflow(1)
            if ov { throw BizError.range("答えが範囲に入りません", errorCode: rangeCode) }
            q = q2
        }
        let v = try signed(q, (a < 0) != (b < 0), rangeCode: rangeCode)
        if v > limit || v < -limit { throw BizError.range("答えが範囲に入りません", errorCode: rangeCode) }
        return v
    }

    /// n ÷ d（d > 0）を端数処理した整数（多倍長）。負の n は 0 を中心に対称
    public static func bigRoundDiv(_ n: Big, _ d: Big, _ mode: Int) throws -> Big {
        if d.sign <= 0 { throw BizError.invalid("割る数が 0 以下です", errorCode: BizcoreErrorCodes.badDivisor) }
        if !validMode(mode) { throw BizError.invalid("端数処理の番号が不正です", errorCode: ComErrorCodes.badEnum) }
        var (q, r) = n.abs.quoRem(d)
        if !r.isZero {
            var up = false
            if mode == roundDown {
                up = false
            } else if mode == roundUp {
                up = true
            } else {
                let c = r.shl(1)
                if c > d {
                    up = true
                } else if c < d {
                    up = false
                } else {
                    up = mode == halfUp ? true : (mode == halfEven ? q.isOdd : false)
                }
            }
            if up { q = q + Big.one }
        }
        return n.isNeg ? q.negated : q
    }

    /// n（0 以上）の平方根の整数部（浮動小数点を使わない）
    public static func isqrt(_ n: Big) throws -> Big {
        guard let r = n.isqrt() else { throw BizError.invalid("負の数の平方根です", errorCode: BizcoreErrorCodes.negativeSqrt) }
        return r
    }

    /// 床の割り算（b > 0）
    public static func floorDiv(_ a: Int, _ b: Int) -> Int {
        let q = a / b
        return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q
    }

    /// 0 以上 b 未満の余り（b > 0）
    public static func floorMod(_ a: Int, _ b: Int) -> Int {
        let r = a % b
        return r < 0 ? r + b : r
    }

    /// 10^k（k は 0〜18）。外は !RANGE
    public static func pow10(_ k: Int) throws -> Int {
        if k < 0 || k > 18 { throw BizError.range("桁が大きすぎます") }
        var r = 1
        for _ in 0..<k { r *= 10 }
        return r
    }

    /// 文字列の中の整数（spec・表の欄など）。形は -?[0-9]+（ASCII だけ。+・空白・全角は不可）で 18 桁まで。
    /// 形の誤り・18 桁を超える・lo 未満は !INVALID@location。hi を超えると !INVALID@location（rangeIsError なら !RANGE）。
    public static func parseAsciiInt(_ s: String, lo: Int? = nil, hi: Int? = nil, location: String? = nil,
                                     rangeIsError: Bool = false) throws -> Int {
        var body = Array(s.utf8)
        var negative = false
        if body.first == 0x2D {
            negative = true
            body.removeFirst()
        }
        if !isAsciiDigits(body) || body.count > 18 { throw BizError.invalid(at: location, "整数ではありません", errorCode: BizcoreErrorCodes.notInteger) }
        var v = 0
        for c in body { v = v * 10 + Int(c - 0x30) }
        if negative { v = -v }
        if let l = lo, v < l { throw BizError.invalid(at: location, "範囲の外です", errorCode: BizcoreErrorCodes.integerNotAllowed) }
        if let h = hi, v > h {
            if rangeIsError { throw BizError.range("範囲の外です", errorCode: BizcoreErrorCodes.integerTooLarge) }
            throw BizError.invalid(at: location, "範囲の外です", errorCode: BizcoreErrorCodes.integerNotAllowed)
        }
        return v
    }

}
