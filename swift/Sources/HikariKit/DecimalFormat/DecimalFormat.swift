// 10 進の形式（パック・ゾーン・2 進）（decimal_format.*）。

enum DecimalFormatCore {
    static let maxDigits = 18

    static func checkDigits(_ digits: Int) throws -> Int {
        if digits < 1 || digits > maxDigits { throw BizError.invalid("桁数が 1〜18 の外です") }
        return digits
    }

    @discardableResult
    static func checkEnum(_ v: Int, _ n: Int) throws -> Int {
        if v < 0 || v >= n { throw BizError.invalid("番号が不正です") }
        return v
    }

    static func pow10(_ k: Int) -> Int {
        var r = 1
        for _ in 0..<k { r *= 10 }
        return r
    }

    /// 値を桁数に収めた (絶対値, 負か)。overflow 0 はあふれたら !RANGE・1 は桁を切り捨てる
    static func storeMagnitude(_ value: Int, _ digits: Int, _ signed: Bool, _ overflow: Int) throws -> (Int, Bool) {
        if overflow != 0 && overflow != 1 { throw BizError.invalid("あふれの扱いの番号が不正です") }
        let lim = pow10(digits)
        var neg = value < 0
        var a = value < 0 ? -value : value
        if overflow == 0 {
            if a >= lim || (neg && !signed) { throw BizError.range("桁があふれます") }
            return (a, neg)
        }
        a %= lim
        if !signed || a == 0 { neg = false }
        return (a, neg)
    }

    static func padDigits(_ a: Int, _ digits: Int) -> [UInt8] {
        let s = Array(String(a).utf8)
        return s.count >= digits ? s : [UInt8](repeating: 0x30, count: digits - s.count) + s
    }

    static func digitsToInt(_ d: [UInt8]) throws -> Int {
        var i = 0
        while i < d.count && d[i] == 0x30 { i += 1 }
        let t = d[i...]
        if t.count > 18 { throw BizError.range("18 桁を超えます") }
        return t.reduce(0) { $0 * 10 + Int($1 - 0x30) }
    }
}

public enum DecimalFormatPacked {
    private typealias C = DecimalFormatCore
    private static let maxPackedBytes = 16

    private static func packedSign(_ sign: UInt8, _ style: Int, _ signed: Bool) -> (Bool, Bool) {
        if style == 2 { return (sign == 0xD, true) }
        if !signed { return (false, sign == 0xF) }
        if style == 0 {
            switch sign {
            case 0xC, 0xF: return (false, true)
            case 0xD: return (true, true)
            default: return (false, false)
            }
        }
        switch sign {
        case 0xA, 0xC, 0xE, 0xF: return (false, true)
        case 0xB, 0xD: return (true, true)
        default: return (false, false)
        }
    }

    private static func packedRead(_ data: [UInt8], _ style: Int, _ signed: Bool) -> ([UInt8], Bool)? {
        if data.isEmpty { return nil }
        var nib: [UInt8] = []
        for b in data {
            nib.append(b >> 4)
            nib.append(b & 15)
        }
        let last = nib.removeLast()
        var digits: [UInt8] = []
        for d in nib {
            if d > 9 { return nil }
            digits.append(0x30 + d)
        }
        let (neg, ok) = packedSign(last, style, signed)
        if !ok { return nil }
        return (digits, neg)
    }

    public static func encode(_ value: Int, _ digits: Int, _ signed: Bool, _ positiveSign: Int, _ overflow: Int) throws -> [UInt8] {
        try C.checkEnum(positiveSign, 2)
        try C.checkEnum(overflow, 2)
        try Bz.checkLongArg(value)
        let dg = try C.checkDigits(digits)
        let (a, neg) = try C.storeMagnitude(value, dg, signed, overflow)
        let sign: UInt8 = !signed ? 0xF : (neg ? 0xD : (positiveSign == 0 ? 0xC : 0xF))
        var nibbles = C.padDigits(a, dg).map { $0 - 0x30 }
        if dg % 2 == 0 { nibbles.insert(0, at: 0) }
        nibbles.append(sign)
        var out: [UInt8] = []
        var i = 0
        while i < nibbles.count {
            out.append((nibbles[i] << 4) | nibbles[i + 1])
            i += 2
        }
        return out
    }

    public static func decode(_ data: [UInt8], _ style: Int, _ signed: Bool) throws -> Int {
        try C.checkEnum(style, 3)
        guard let (digits, neg) = packedRead(data, style, signed) else { throw BizError.parse("読み取れません") }
        if data.count > maxPackedBytes { throw BizError.range("バイト数が多すぎます") }
        let v = try C.digitsToInt(digits)
        return neg ? -v : v
    }

    public static func isValid(_ data: [UInt8], _ style: Int, _ signed: Bool) throws -> Bool {
        try C.checkEnum(style, 3)
        return packedRead(data, style, signed) != nil
    }
}

public enum DecimalFormatZoned {
    private typealias C = DecimalFormatCore
    private static let maxZonedBytes = 31
    private static let posLetters = Array("{ABCDEFGHI".utf8)
    private static let negLetters = Array("}JKLMNOPQR".utf8)

    private static func zonedRead(_ data: [UInt8], _ style: Int, _ signed: Bool) -> ([UInt8], Bool)? {
        if data.isEmpty { return nil }
        var digs: [UInt8] = []
        var neg = false
        for (i, b) in data.enumerated() {
            let last = i == data.count - 1
            var d: UInt8
            switch style {
            case 0, 1:
                let z = b >> 4
                let dd = b & 15
                if dd > 9 { return nil }
                d = dd
                if !last || !signed {
                    if z != 0xF { return nil }
                } else {
                    var n = false
                    var ok = false
                    if style == 0 {
                        switch z {
                        case 0xC, 0xF: (n, ok) = (false, true)
                        case 0xD: (n, ok) = (true, true)
                        default: break
                        }
                    } else {
                        switch z {
                        case 0xA, 0xC, 0xE, 0xF: (n, ok) = (false, true)
                        case 0xB, 0xD: (n, ok) = (true, true)
                        default: break
                        }
                    }
                    if !ok { return nil }
                    neg = n
                }
            case 2:
                if b >= 0x30 && b <= 0x39 {
                    d = b - 0x30
                } else if last && signed && b >= 0x70 && b <= 0x79 {
                    d = b - 0x70
                    neg = true
                } else {
                    return nil
                }
            default:
                if last && signed {
                    if let p = posLetters.firstIndex(of: b) {
                        d = UInt8(p)
                    } else if let p = negLetters.firstIndex(of: b) {
                        d = UInt8(p)
                        neg = true
                    } else {
                        return nil
                    }
                } else if b >= 0x30 && b <= 0x39 {
                    d = b - 0x30
                } else {
                    return nil
                }
            }
            digs.append(0x30 + d)
        }
        return (digs, neg)
    }

    public static func encode(_ value: Int, _ digits: Int, _ signed: Bool, _ style: Int, _ positiveSign: Int, _ overflow: Int) throws -> [UInt8] {
        try C.checkEnum(style, 4)
        try C.checkEnum(positiveSign, 2)
        try C.checkEnum(overflow, 2)
        try Bz.checkLongArg(value)
        let dg = try C.checkDigits(digits)
        let (a, neg) = try C.storeMagnitude(value, dg, signed, overflow)
        let ds = C.padDigits(a, dg)
        var out: [UInt8] = []
        let ebcdic = style == 0 || style == 1
        for (i, c) in ds.enumerated() {
            let d = c - 0x30
            let last = i == dg - 1
            if ebcdic {
                var zone: UInt8 = 0xF
                if last && signed { zone = neg ? 0xD : (positiveSign == 0 ? 0xC : 0xF) }
                out.append(zone * 16 + d)
            } else if style == 2 {
                out.append((last && signed && neg ? 0x70 : 0x30) + d)
            } else if last && signed {
                out.append(neg ? negLetters[Int(d)] : posLetters[Int(d)])
            } else {
                out.append(0x30 + d)
            }
        }
        return out
    }

    public static func decode(_ data: [UInt8], _ style: Int, _ signed: Bool) throws -> Int {
        try C.checkEnum(style, 4)
        guard let (digits, neg) = zonedRead(data, style, signed) else { throw BizError.parse("読み取れません") }
        if data.count > maxZonedBytes { throw BizError.range("バイト数が多すぎます") }
        let v = try C.digitsToInt(digits)
        return neg ? -v : v
    }

    public static func isValid(_ data: [UInt8], _ style: Int, _ signed: Bool) throws -> Bool {
        try C.checkEnum(style, 4)
        return zonedRead(data, style, signed) != nil
    }
}

public enum DecimalFormatBinary {
    private typealias C = DecimalFormatCore

    private static func binSize(_ digits: Int, _ table: Int) -> Int {
        if table == 0 { return digits <= 4 ? 2 : (digits <= 9 ? 4 : 8) }
        return digits <= 2 ? 1 : (digits <= 4 ? 2 : (digits <= 9 ? 4 : 8))
    }

    public static func size(_ digits: Int, _ table: Int) throws -> Int {
        try C.checkEnum(table, 2)
        return binSize(try C.checkDigits(digits), table)
    }

    public static func encode(_ value: Int, _ digits: Int, _ signed: Bool, _ endian: Int, _ table: Int, _ overflow: Int) throws -> [UInt8] {
        try C.checkEnum(endian, 2)
        try C.checkEnum(table, 2)
        try C.checkEnum(overflow, 3)
        try Bz.checkLongArg(value)
        let dg = try C.checkDigits(digits)
        let size = binSize(dg, table)
        let v: UInt64
        if overflow == 2 {
            v = UInt64(bitPattern: Int64(value))
        } else {
            let (a, neg) = try C.storeMagnitude(value, dg, signed, overflow)
            v = UInt64(bitPattern: Int64(neg ? -a : a))
        }
        var out = [UInt8](repeating: 0, count: size)
        for i in 0..<size {
            let b = UInt8(truncatingIfNeeded: v >> UInt64(8 * i))
            if endian == 0 { out[size - 1 - i] = b } else { out[i] = b }
        }
        return out
    }

    public static func decode(_ data: [UInt8], _ digits: Int, _ signed: Bool, _ endian: Int, _ table: Int, _ check: Bool) throws -> Int {
        try C.checkEnum(endian, 2)
        try C.checkEnum(table, 2)
        let dg = try C.checkDigits(digits)
        let size = binSize(dg, table)
        if data.count != size { throw BizError.parse("バイト数が合いません") }
        var u: UInt64 = 0
        for i in 0..<size {
            let b = endian == 0 ? data[i] : data[size - 1 - i]
            u = (u << 8) | UInt64(b)
        }
        var v: Int
        if size == 8 {
            if signed {
                v = Int(Int64(bitPattern: u))
                if v == Int.min { throw BizError.range("64 ビットに入りません") }
            } else {
                if u > UInt64(Int.max) { throw BizError.range("64 ビットに入りません") }
                v = Int(u)
            }
        } else {
            v = Int(u)
            if signed && u >= UInt64(1) << UInt64(size * 8 - 1) { v -= 1 << (size * 8) }
        }
        if check && (v < 0 ? -v : v) >= C.pow10(dg) { throw BizError.range("PICTURE の桁数に収まりません") }
        return v
    }
}
