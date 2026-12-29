// 小さな多倍長整数（符号つき・任意の長さ。32 ビットずつのリム）。docs/boundary-rules.md §3.3b。
// 足す・引く・掛ける・割る（0 の方への切り捨てと床）・比べる・64 ビットへの変換・10 進の読み書き・整数の平方根。

/// 符号つき多倍長整数。mag は絶対値（下位のリムが先。末尾に 0 を持たない）。0 は neg == false。
public struct Big: Comparable, Hashable, CustomStringConvertible {
    var neg: Bool
    var mag: [UInt32]

    private static func trim(_ v: inout [UInt32]) {
        while let l = v.last, l == 0 { v.removeLast() }
    }

    private init(neg: Bool, mag: [UInt32]) {
        var m = mag
        Big.trim(&m)
        self.mag = m
        self.neg = neg && !m.isEmpty
    }

    public static let zero = Big(neg: false, mag: [])
    public static let one = Big(1)

    public init(_ v: Int) {
        let a = v.magnitude
        self.init(neg: v < 0, mag: [UInt32(truncatingIfNeeded: a), UInt32(truncatingIfNeeded: a >> 32)])
    }

    private static func cmpMag(_ a: [UInt32], _ b: [UInt32]) -> Int {
        if a.count != b.count { return a.count < b.count ? -1 : 1 }
        var i = a.count - 1
        while i >= 0 {
            if a[i] != b[i] { return a[i] < b[i] ? -1 : 1 }
            i -= 1
        }
        return 0
    }

    private static func addMag(_ x: [UInt32], _ y: [UInt32]) -> [UInt32] {
        let (a, b) = x.count >= y.count ? (x, y) : (y, x)
        var out = [UInt32]()
        out.reserveCapacity(a.count + 1)
        var carry: UInt64 = 0
        for i in 0..<a.count {
            let s = UInt64(a[i]) + (i < b.count ? UInt64(b[i]) : 0) + carry
            out.append(UInt32(truncatingIfNeeded: s))
            carry = s >> 32
        }
        if carry != 0 { out.append(UInt32(carry)) }
        return out
    }

    /// a − b（a ≥ b）
    private static func subMag(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        var out = [UInt32]()
        out.reserveCapacity(a.count)
        var borrow: Int64 = 0
        for i in 0..<a.count {
            var d = Int64(a[i]) - borrow - (i < b.count ? Int64(b[i]) : 0)
            if d < 0 {
                d += 1 << 32
                borrow = 1
            } else {
                borrow = 0
            }
            out.append(UInt32(truncatingIfNeeded: d))
        }
        trim(&out)
        return out
    }

    /// 掛け算。短いほうが 40 リム以上なら Karatsuba 法（結果は教科書どおりの掛け算と同じ）
    private static func mulMag(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        if a.isEmpty || b.isEmpty { return [] }
        if min(a.count, b.count) < 40 { return mulSchool(a, b) }
        let h = (max(a.count, b.count) + 1) / 2
        func lo(_ x: [UInt32]) -> [UInt32] {
            var v = Array(x.prefix(h))
            trim(&v)
            return v
        }
        func hi(_ x: [UInt32]) -> [UInt32] { x.count > h ? Array(x[h...]) : [] }
        var out = [UInt32](repeating: 0, count: a.count + b.count + 1)
        func addAt(_ x: [UInt32], _ off: Int) {
            var carry: UInt64 = 0
            var i = 0
            while i < x.count || carry != 0 {
                let t = UInt64(out[off + i]) + (i < x.count ? UInt64(x[i]) : 0) + carry
                out[off + i] = UInt32(truncatingIfNeeded: t)
                carry = t >> 32
                i += 1
            }
        }
        let a0 = lo(a), a1 = hi(a), b0 = lo(b), b1 = hi(b)
        if b1.isEmpty {
            addAt(mulMag(a0, b), 0)
            addAt(mulMag(a1, b), h)
        } else if a1.isEmpty {
            addAt(mulMag(a, b0), 0)
            addAt(mulMag(a, b1), h)
        } else {
            let z0 = mulMag(a0, b0)
            let z2 = mulMag(a1, b1)
            let z1 = subMag(subMag(mulMag(addMag(a0, a1), addMag(b0, b1)), z0), z2)
            addAt(z0, 0)
            addAt(z1, h)
            addAt(z2, 2 * h)
        }
        trim(&out)
        return out
    }

    private static func mulSchool(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        if a.isEmpty || b.isEmpty { return [] }
        var out = [UInt32](repeating: 0, count: a.count + b.count)
        for i in 0..<a.count {
            let x = UInt64(a[i])
            var carry: UInt64 = 0
            for j in 0..<b.count {
                let t = x * UInt64(b[j]) + UInt64(out[i + j]) + carry
                out[i + j] = UInt32(truncatingIfNeeded: t)
                carry = t >> 32
            }
            var k = i + b.count
            while carry != 0 {
                let t = UInt64(out[k]) + carry
                out[k] = UInt32(truncatingIfNeeded: t)
                carry = t >> 32
                k += 1
            }
        }
        trim(&out)
        return out
    }

    /// 1 リムで割る。(商, 余り)
    private static func divremSmall(_ a: [UInt32], _ d: UInt32) -> ([UInt32], UInt32) {
        var q = [UInt32](repeating: 0, count: a.count)
        var rem: UInt64 = 0
        var i = a.count - 1
        while i >= 0 {
            let cur = (rem << 32) | UInt64(a[i])
            q[i] = UInt32(truncatingIfNeeded: cur / UInt64(d))
            rem = cur % UInt64(d)
            i -= 1
        }
        trim(&q)
        return (q, UInt32(rem))
    }

    private static func shlMag(_ a: [UInt32], _ bits: Int) -> [UInt32] {
        if a.isEmpty { return [] }
        let limbs = bits / 32
        let sh = bits % 32
        var out = [UInt32](repeating: 0, count: limbs)
        if sh == 0 {
            out.append(contentsOf: a)
        } else {
            var carry: UInt32 = 0
            for x in a {
                out.append((x << UInt32(sh)) | carry)
                carry = x >> UInt32(32 - sh)
            }
            if carry != 0 { out.append(carry) }
        }
        return out
    }

    private static func shrMag(_ a: [UInt32], _ bits: Int) -> [UInt32] {
        let limbs = bits / 32
        let sh = bits % 32
        if limbs >= a.count { return [] }
        let src = Array(a[limbs...])
        var out = [UInt32]()
        out.reserveCapacity(src.count)
        if sh == 0 {
            out.append(contentsOf: src)
        } else {
            for i in 0..<src.count {
                let hi: UInt32 = i + 1 < src.count ? src[i + 1] << UInt32(32 - sh) : 0
                out.append((src[i] >> UInt32(sh)) | hi)
            }
        }
        trim(&out)
        return out
    }

    /// 商と余り（Knuth のアルゴリズム D）。b は 0 でない。
    private static func divremMag(_ a: [UInt32], _ b: [UInt32]) -> ([UInt32], [UInt32]) {
        if cmpMag(a, b) < 0 { return ([], a) }
        if b.count == 1 {
            let (q, r) = divremSmall(a, b[0])
            return (q, r == 0 ? [] : [r])
        }
        let s = b[b.count - 1].leadingZeroBitCount
        let v = shlMag(b, s)
        var u = shlMag(a, s)
        if u.count == a.count { u.append(0) }
        let n = v.count
        let m = u.count - n - 1
        var q = [UInt32](repeating: 0, count: m + 1)
        let base: UInt64 = 1 << 32
        var j = m
        while j >= 0 {
            let num = (UInt64(u[j + n]) << 32) | UInt64(u[j + n - 1])
            var qhat = num / UInt64(v[n - 1])
            var rhat = num % UInt64(v[n - 1])
            while qhat >= base || qhat * UInt64(v[n - 2]) > ((rhat << 32) | UInt64(u[j + n - 2])) {
                qhat -= 1
                rhat += UInt64(v[n - 1])
                if rhat >= base { break }
            }
            var borrow: Int64 = 0
            var carry: UInt64 = 0
            for i in 0..<n {
                let p = qhat * UInt64(v[i]) + carry
                carry = p >> 32
                let t = Int64(u[i + j]) - borrow - Int64(p & 0xFFFF_FFFF)
                if t < 0 {
                    u[i + j] = UInt32(truncatingIfNeeded: t + (1 << 32))
                    borrow = 1
                } else {
                    u[i + j] = UInt32(truncatingIfNeeded: t)
                    borrow = 0
                }
            }
            let t = Int64(u[j + n]) - borrow - Int64(carry)
            if t < 0 {
                u[j + n] = UInt32(truncatingIfNeeded: t + (1 << 32))
                qhat -= 1
                var c: UInt64 = 0
                for i in 0..<n {
                    let s2 = UInt64(u[i + j]) + UInt64(v[i]) + c
                    u[i + j] = UInt32(truncatingIfNeeded: s2)
                    c = s2 >> 32
                }
                u[j + n] = UInt32(truncatingIfNeeded: UInt64(u[j + n]) + c)
            } else {
                u[j + n] = UInt32(truncatingIfNeeded: t)
            }
            q[j] = UInt32(truncatingIfNeeded: qhat)
            j -= 1
        }
        trim(&q)
        u.removeLast(u.count - n)
        trim(&u)
        return (q, shrMag(u, s))
    }

    public var isZero: Bool { mag.isEmpty }
    public var isNeg: Bool { neg }

    /// 符号（−1・0・1）
    public var sign: Int { mag.isEmpty ? 0 : (neg ? -1 : 1) }

    public var negated: Big { Big(neg: !neg, mag: mag) }
    public var abs: Big { Big(neg: false, mag: mag) }

    public static func + (a: Big, b: Big) -> Big {
        if a.neg == b.neg { return Big(neg: a.neg, mag: addMag(a.mag, b.mag)) }
        let c = cmpMag(a.mag, b.mag)
        if c == 0 { return .zero }
        if c > 0 { return Big(neg: a.neg, mag: subMag(a.mag, b.mag)) }
        return Big(neg: b.neg, mag: subMag(b.mag, a.mag))
    }

    public static func - (a: Big, b: Big) -> Big { a + b.negated }
    public static prefix func - (a: Big) -> Big { a.negated }
    public static func * (a: Big, b: Big) -> Big { Big(neg: a.neg != b.neg, mag: mulMag(a.mag, b.mag)) }
    public static func + (a: Big, b: Int) -> Big { a + Big(b) }
    public static func - (a: Big, b: Int) -> Big { a - Big(b) }
    public static func * (a: Big, b: Int) -> Big { a * Big(b) }

    /// 0 の方への切り捨ての商と、被除数と同じ符号の余り。割る数は 0 でない（呼ぶ側が除く）
    public func quoRem(_ d: Big) -> (Big, Big) {
        precondition(!d.isZero, "0 で割ります")
        let (q, r) = Big.divremMag(mag, d.mag)
        return (Big(neg: neg != d.neg, mag: q), Big(neg: neg, mag: r))
    }

    /// 床の割り算の商と余り（余りは割る数と同じ符号）
    public func divModFloor(_ d: Big) -> (Big, Big) {
        let (q, r) = quoRem(d)
        if !r.isZero && (r.neg != d.neg) { return (q - Big.one, r + d) }
        return (q, r)
    }

    /// 2^bits 倍
    public func shl(_ bits: Int) -> Big { Big(neg: neg, mag: Big.shlMag(mag, bits)) }

    /// 10^k
    public static func pow10(_ k: Int) -> Big {
        var r = Big.one
        var left = k
        let ten9 = Big(1_000_000_000)
        while left >= 9 {
            r = r * ten9
            left -= 9
        }
        var t = 1
        for _ in 0..<left { t *= 10 }
        return r * Big(t)
    }

    /// 絶対値のビットの数（0 は 0）
    public var bitLength: Int {
        guard let top = mag.last else { return 0 }
        return mag.count * 32 - top.leadingZeroBitCount
    }

    /// 絶対値の最下位のビットが立っているか
    public var isOdd: Bool { (mag.first ?? 0) & 1 == 1 }

    /// Int に入れば返す（Int.min も入る）
    public var asInt: Int? {
        if mag.count > 2 { return nil }
        let a = UInt64(mag.first ?? 0) | (UInt64(mag.count > 1 ? mag[1] : 0) << 32)
        if neg {
            if a <= (1 << 63) { return a == (1 << 63) ? Int.min : -Int(a) }
            return nil
        }
        return a <= UInt64(Int.max) ? Int(a) : nil
    }

    /// 10 進の文字列（ASCII の数字だけ。符号なし）から。空・数字以外は nil
    public static func parseDigits<S: Sequence>(_ s: S) -> Big? where S.Element == UInt8 {
        let b = Array(s)
        if b.isEmpty || !b.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) { return nil }
        if b.count > 2000 { return parseDC(b[...]) }
        var r = Big.zero
        var i = 0
        let ten9 = Big(1_000_000_000)
        while i < b.count {
            let end = min(i + 9, b.count)
            var chunk = 0
            var scale = 1
            for c in b[i..<end] {
                chunk = chunk * 10 + Int(c - 0x30)
                scale *= 10
            }
            r = (end - i == 9 ? r * ten9 : r * Big(scale)) + Big(chunk)
            i = end
        }
        return r
    }

    /// 長い数字列は分割統治（上半分 × 10^(下半分の桁数) + 下半分）。10 のべきは 2 乗で作って使い回す
    private static func parseDC(_ d: ArraySlice<UInt8>) -> Big {
        var pows: [Int: Big] = [:]
        func p10(_ k: Int) -> Big {
            if let v = pows[k] { return v }
            let v = k == 1 ? Big(10) : (k % 2 == 0 ? p10(k / 2) * p10(k / 2) : p10(k - 1) * Big(10))
            pows[k] = v
            return v
        }
        func go(_ d: ArraySlice<UInt8>) -> Big {
            if d.count <= 2000 {
                var r = Big.zero
                var i = d.startIndex
                let ten9 = Big(1_000_000_000)
                while i < d.endIndex {
                    let end = min(i + 9, d.endIndex)
                    var chunk = 0
                    var scale = 1
                    for c in d[i..<end] {
                        chunk = chunk * 10 + Int(c - 0x30)
                        scale *= 10
                    }
                    r = (end - i == 9 ? r * ten9 : r * Big(scale)) + Big(chunk)
                    i = end
                }
                return r
            }
            var k = 1
            while k * 2 < d.count { k *= 2 }
            let mid = d.endIndex - k
            return go(d[d.startIndex..<mid]) * p10(k) + go(d[mid...])
        }
        return go(d)
    }

    public static func parseDigits(_ s: String) -> Big? { parseDigits(s.utf8) }

    /// 平方根の整数部（負は nil）
    public func isqrt() -> Big? {
        if neg { return nil }
        if isZero { return .zero }
        var y = Big.one.shl((bitLength + 1) / 2)
        var x = y
        let two = Big(2)
        repeat {
            x = y
            let (q, _) = quoRem(x)
            y = (x + q).quoRem(two).0
        } while y < x
        return x
    }

    public static func < (a: Big, b: Big) -> Bool {
        switch (a.neg, b.neg) {
        case (false, true): return false
        case (true, false): return true
        case (false, false): return cmpMag(a.mag, b.mag) < 0
        case (true, true): return cmpMag(b.mag, a.mag) < 0
        }
    }

    public var description: String {
        if mag.isEmpty { return "0" }
        var parts: [UInt32] = []
        var cur = mag
        while !cur.isEmpty {
            let (q, r) = Big.divremSmall(cur, 1_000_000_000)
            parts.append(r)
            cur = q
        }
        var s = neg ? "-" : ""
        s += String(parts.removeLast())
        while let p = parts.popLast() {
            let t = String(p)
            s += String(repeating: "0", count: 9 - t.utf8.count) + t
        }
        return s
    }
}

// エラーの文に「見る引数」を足すとき、整数として扱う（ComErrorDetail.swift）
extension Big: LookNumber {
    var lookDecimal: String { description }
}
