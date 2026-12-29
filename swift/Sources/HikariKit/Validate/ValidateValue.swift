// 入力の検査（validate）: 値の検査（validate.value.*）と、検査の理由の表。

enum ValidateCore {
    static func reason(_ code: Int) -> String {
        switch code {
        case 101: return "必須項目が空です"
        case 111: return "整数ではありません"
        case 112: return "小数の形（桁数・小数点以下の桁数）が違います"
        case 113: return "日付として読めません"
        case 114: return "時刻として読めません"
        case 115: return "年月として読めません"
        case 116: return "真偽の値として読めません"
        case 117: return "郵便番号の形ではありません"
        case 118: return "電話番号として読めません"
        case 119: return "メールアドレスの形ではありません"
        case 120: return "使えない文字が含まれています"
        case 121: return "CP932 で表せない文字が含まれています"
        case 131: return "個人番号として正しくありません"
        case 132: return "法人番号として正しくありません"
        case 133: return "適格請求書発行事業者の登録番号として正しくありません"
        case 134: return "GTIN（JAN）として正しくありません"
        case 135: return "検査数字（Luhn）が合いません"
        case 141: return "長すぎます"
        case 142: return "短すぎます"
        case 143: return "長さが決まりと違います"
        case 151: return "最小値より小さいです"
        case 152: return "最大値より大きいです"
        case 153: return "日付が早すぎます"
        case 154: return "日付が遅すぎます"
        case 161: return "形式（マスク）に合いません"
        case 162: return "先頭が決まりと違います"
        case 163: return "末尾が決まりと違います"
        case 171: return "選べる値にありません"
        case 172: return "使えない値です"
        case 181: return "前の列が後の列より大きいです"
        case 182: return "前の列が後の列以上です"
        case 183: return "2 つの列が同じではありません"
        case 184: return "2 つの列が同じです"
        case 185: return "値を比べられません"
        case 186: return "合計が各列の和と合いません"
        case 187: return "合計が積と合いません"
        case 188: return "条件の列が決まった値のとき、必須の列が空です"
        case 189: return "どの列も空です（どれか 1 つは必要）"
        case 191: return "参照先にありません"
        case 201: return "合計が明細の和と合いません"
        case 202: return "明細に対応する合計がありません"
        case 203: return "金額として読めません"
        default: return ""
        }
    }

    static let reasonCodes = [101, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 131, 132, 133, 134, 135, 141, 142, 143, 151,
                              152, 153, 154, 161, 162, 163, 171, 172, 181, 182, 183, 184, 185, 186, 187, 188, 189, 191, 201, 202, 203]
}

public enum ValidateValue {
    private typealias M = Mg

    static func dateParts(_ t: String, _ sep: String) -> (Int, Int, Int)? {
        let r = cps(t)
        let y: Cps, mo: Cps, d: Cps
        if !sep.isEmpty {
            guard let sr = sep.unicodeScalars.first else { return nil }
            if r.count != 10 || r[4] != sr || r[7] != sr { return nil }
            (y, mo, d) = (Array(r[0..<4]), Array(r[5..<7]), Array(r[8..<10]))
        } else {
            if r.count != 8 { return nil }
            (y, mo, d) = (Array(r[0..<4]), Array(r[4..<6]), Array(r[6..<8]))
        }
        if !(y.isAsciiDigits && mo.isAsciiDigits && d.isAsciiDigits) { return nil }
        let yi = y.atoi, mi = mo.atoi, di = d.atoi
        if yi < 1 || mi < 1 || mi > 12 || di < 1 || di > DatesCore.dim(yi, mi) { return nil }
        return (yi, mi, di)
    }

    private static let atext = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-".unicodeScalars)
    private static let alnumDash = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-".unicodeScalars)

    private static func between(_ o: UInt32, _ a: UInt32, _ b: UInt32) -> Bool { o >= a && o <= b }

    private static func classMatches(_ bit: Int, _ o: UInt32) -> Bool {
        switch bit {
        case 1: return between(o, 0x30, 0x39)
        case 2: return between(o, 0x41, 0x5A)
        case 4: return between(o, 0x61, 0x7A)
        case 8: return between(o, 0x21, 0x7E) && !(between(o, 0x30, 0x39) || between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A))
        case 16: return o == 0x20
        case 32: return between(o, 0x30A1, 0x30F6) || o == 0x30FB || o == 0x30FC
        case 64: return between(o, 0x3041, 0x3096) || o == 0x30FC
        case 128: return between(o, 0xFF61, 0xFF9F)
        case 256: return o == 0x3000
        case 512: return between(o, 0xFF10, 0xFF19) || between(o, 0xFF21, 0xFF3A) || between(o, 0xFF41, 0xFF5A)
        default: return between(o, 0x4E00, 0x9FFF) || between(o, 0x3400, 0x4DBF) || o == 0x3005 || o == 0x3006
        }
    }

    private static let classBits = [1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]

    struct MaskItem {
        var lit: Bool
        var ch: Unicode.Scalar
    }

    static func maskParse(_ mask: String) throws -> [MaskItem] {
        let r = cps(mask)
        var out: [MaskItem] = []
        var i = 0
        let metas = Set("9AaZN*K".unicodeScalars)
        while i < r.count {
            let c = r[i]
            if c == "\\" {
                if i + 1 >= r.count { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badMask) }
                out.append(MaskItem(lit: true, ch: r[i + 1]))
                i += 2
            } else {
                out.append(MaskItem(lit: !metas.contains(c), ch: c))
                i += 1
            }
        }
        return out
    }

    private static func maskOk(_ it: MaskItem, _ c: Unicode.Scalar) -> Bool {
        if it.lit { return c == it.ch }
        let o = c.value
        switch it.ch {
        case "9": return between(o, 0x30, 0x39)
        case "A": return between(o, 0x41, 0x5A)
        case "a": return between(o, 0x61, 0x7A)
        case "Z": return between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A)
        case "N": return between(o, 0x30, 0x39) || between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A)
        case "*": return true
        default: return between(o, 0x30A1, 0x30F6) || o == 0x30FB || o == 0x30FC
        }
    }

    private static func dropSign(_ t: Cps) -> Cps {
        if t.first == "+" || t.first == "-" { return Array(t.dropFirst()) }
        return t
    }

    static func isIntegerInner(_ t: String) -> Bool {
        let body = dropSign(cps(t))
        return body.isAsciiDigits && body.count <= 38
    }

    static func isDecimalInner(_ t: String, _ prec: Int, _ scale: Int) throws -> Bool {
        if prec < 1 || prec > 38 || scale < 0 || scale > prec { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badDecimalSpec) }
        let body = dropSign(cps(t))
        var ip = body
        var fp: Cps = []
        var dot = false
        if let i = body.firstIndex(of: ".") {
            ip = Array(body[..<i])
            fp = Array(body[(i + 1)...])
            dot = true
        }
        if !ip.isAsciiDigits || (dot && !fp.isAsciiDigits) { return false }
        var k = 0
        while k < ip.count && ip[k] == "0" { k += 1 }
        return fp.count <= scale && ip.count - k <= prec - scale
    }

    static func isDateInner(_ t: String, _ mode: Int) throws -> Bool {
        if mode < 0 || mode > 2 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        if mode == 2 { return (try? DateText.parseDate(t)) != nil }
        if dateParts(t, "-") != nil { return true }
        if mode == 1 {
            if dateParts(t, "/") != nil { return true }
            return dateParts(t, "") != nil
        }
        return false
    }

    static func isTimeInner(_ t: String, _ mode: Int) throws -> Bool {
        if mode < 0 || mode > 2 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let r = cps(t)
        let n = mode == 2 ? 8 : 5
        if r.count != n || r[2] != ":" || (mode == 2 && r[5] != ":") { return false }
        let hh = Array(r[0..<2]), mm = Array(r[3..<5])
        let ss: Cps = mode == 2 ? Array(r[6..<8]) : ["0", "0"]
        if !(hh.isAsciiDigits && mm.isAsciiDigits && ss.isAsciiDigits) { return false }
        let h = hh.atoi, mi = mm.atoi, s = ss.atoi
        if mode == 1 && h == 24 { return mi == 0 }
        return h <= 23 && mi <= 59 && s <= 59
    }

    static func isYearMonthInner(_ t: String) -> Bool {
        let r = cps(t)
        if r.count != 7 || r[4] != "-" || !Array(r[0..<4]).isAsciiDigits || !Array(r[5..<7]).isAsciiDigits { return false }
        let mo = Array(r[5..<7]).atoi
        return Array(r[0..<4]).atoi >= 1 && mo >= 1 && mo <= 12
    }

    static func isPostalInner(_ t: String, _ mode: Int) throws -> Bool {
        if mode < 0 || mode > 1 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let r = cps(t)
        if r.count == 8 && r[3] == "-" { return Array(r[0..<3]).isAsciiDigits && Array(r[4..<8]).isAsciiDigits }
        return mode == 1 && r.count == 7 && r.isAsciiDigits
    }

    static func isEmailInner(_ t: String, _ mode: Int) throws -> Bool {
        if mode < 0 || mode > 1 { throw BizError.invalid("不正な値です", errorCode: ComErrorCodes.badEnum) }
        let u = cps(t)
        if u.count > 254 || u.filter({ $0 == "@" }).count != 1 { return false }
        let i = u.firstIndex(of: "@") ?? 0
        let local = Array(u[..<i])
        let domain = Array(u[(i + 1)...])
        if local.count < 1 || local.count > 64 || local.contains(where: { !atext.contains($0) }) { return false }
        if mode == 0 && (local.first == "." || local.last == "." || local.contains(seq: cps(".."))) { return false }
        let labels = domain.splitBy(cps("."))
        if labels.count < 2 { return false }
        for lb in labels {
            if lb.count < 1 || lb.count > 63 || lb.first == "-" || lb.last == "-" || lb.contains(where: { !alnumDash.contains($0) }) { return false }
        }
        return !labels[labels.count - 1].isAsciiDigits
    }

    static func isCharsetInner(_ t: String, _ cl: Int) throws -> Bool {
        if cl < 1 || cl > 2047 { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badCharsetClasses) }
        let bits = classBits.filter { cl & $0 != 0 }
        return t.unicodeScalars.allSatisfy { c in bits.contains { classMatches($0, c.value) } }
    }

    static func matchesMaskInner(_ t: String, _ mask: String) throws -> Bool {
        let mk = try maskParse(mask)
        if mk.isEmpty { throw BizError.invalid("不正な値です", errorCode: ValidateErrorCodes.badMask) }
        let r = cps(t)
        if r.count != mk.count { return false }
        for i in 0..<r.count where !maskOk(mk[i], r[i]) { return false }
        return true
    }

    public static func isInteger(_ t: String) throws -> Bool { isIntegerInner(t) }
    public static func isDecimal(_ t: String, _ prec: Int, _ scale: Int) throws -> Bool { do { return try isDecimalInner(t, prec, scale)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_DECIMAL, [t, prec, scale])
        }
    }
    public static func isDate(_ t: String, _ mode: Int) throws -> Bool { do { return try isDateInner(t, mode)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_DATE, [t, mode])
        }
    }
    public static func isTime(_ t: String, _ mode: Int) throws -> Bool { do { return try isTimeInner(t, mode)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_TIME, [t, mode])
        }
    }
    public static func isYearMonth(_ t: String) throws -> Bool { isYearMonthInner(t) }
    public static func isPostal(_ t: String, _ mode: Int) throws -> Bool { do { return try isPostalInner(t, mode)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_POSTAL, [t, mode])
        }
    }
    public static func isEmail(_ t: String, _ mode: Int) throws -> Bool { do { return try isEmailInner(t, mode)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_EMAIL, [t, mode])
        }
    }
    public static func isCharset(_ t: String, _ classes: Int) throws -> Bool { do { return try isCharsetInner(t, classes)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_IS_CHARSET, [t, classes])
        }
    }
    public static func matchesMask(_ t: String, _ mask: String) throws -> Bool { do { return try matchesMaskInner(t, mask)
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_MATCHES_MASK, [t, mask])
        }
    }

    public static func compareDecimal(_ a: String, _ b: String) throws -> Int { do {
        return M.decCmp(try M.readNumber(a, 0), try M.readNumber(b, 0))
        } catch let lookError {
            throw lookAt(lookError, ValidateErrorCodes.LOOK_VALUE_COMPARE_DECIMAL, [a, b])
        }
    }
}
