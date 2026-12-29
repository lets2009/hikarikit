/// 番号の検査用数字（チェックデジット）。
///
/// `isValid*` は形式の検査だけを行う（実在する番号かどうかは分からない）。
/// 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
/// 必要なら先に `normalize(_:)` を通す。
///
/// `*CheckDigit` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
/// 不正な入力は `HikariKitNumberError`。
public enum CheckDigits {

    // ---- 個人番号（マイナンバー） ------------------------------------------

    /// 個人番号の検査用数字（番号法施行令 第 8 条）。
    /// - Parameter body: 先頭 11 桁
    public static func myNumberCheckDigit(_ body: String) throws -> Int { do {
        try requireDigits(body, 11, "個人番号の先頭 11 桁")
        let d = digitValues(body)
        var sum = 0
        for n in 1...11 {
            let p = d[11 - n]
            let q = n <= 6 ? n + 1 : n - 5
            sum += p * q
        }
        let r = sum % 11
        return r <= 1 ? 0 : 11 - r
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, [body])
        }
    }

    /// 個人番号（12 桁）として正しいか
    public static func isValidMyNumber(_ s: String?) -> Bool {
        guard let s = s, isAsciiDigits(s, 12) else { return false }
        let d = digitValues(s)
        return (try? myNumberCheckDigit(String(s.prefix(11)))) == d[11]
    }

    // ---- 法人番号 -----------------------------------------------------------

    /// 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
    /// - Parameter body: 基礎番号 12 桁
    public static func corporateNumberCheckDigit(_ body: String) throws -> Int { do {
        try requireDigits(body, 12, "法人番号の基礎番号 12 桁")
        let d = digitValues(body)
        var sum = 0
        for n in 1...12 {
            sum += d[12 - n] * (n % 2 == 1 ? 1 : 2)
        }
        return 9 - sum % 9
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, [body])
        }
    }

    /// 法人番号（13 桁）として正しいか
    public static func isValidCorporateNumber(_ s: String?) -> Bool {
        guard let s = s, isAsciiDigits(s, 13) else { return false }
        let d = digitValues(s)
        return (try? corporateNumberCheckDigit(String(s.dropFirst()))) == d[0]
    }

    /// 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
    public static func isValidInvoiceNumber(_ s: String?) -> Bool {
        guard let s = s else { return false }
        let u = Array(s.utf8)
        return u.count == 14 && u[0] == 0x54 && isValidCorporateNumber(String(s.dropFirst()))
    }

    // ---- GTIN（JAN など） ----------------------------------------------------

    /// GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
    /// - Parameter body: 検査用数字を除いた 7・11・12・13 桁
    public static func gtinCheckDigit(_ body: String) throws -> Int { do {
        try requireDigits(body, -1, "GTIN")
        let d = digitValues(body)
        let len = d.count
        if len != 7 && len != 11 && len != 12 && len != 13 {
            throw HikariKitNumberError("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", errorCode: NumberErrorCodes.badGtinLength)
        }
        var sum = 0
        for n in 1...len {
            sum += d[len - n] * (n % 2 == 1 ? 3 : 1)
        }
        return (10 - sum % 10) % 10
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, [body])
        }
    }

    /// GTIN（8・12・13・14 桁）として正しいか
    public static func isValidGtin(_ s: String?) -> Bool {
        guard let s = s, isAsciiDigits(s, -1) else { return false }
        let d = digitValues(s)
        let len = d.count
        if len != 8 && len != 12 && len != 13 && len != 14 { return false }
        return (try? gtinCheckDigit(String(s.prefix(len - 1)))) == d[len - 1]
    }

    // ---- Luhn ---------------------------------------------------------------

    /// Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
    public static func luhnCheckDigit(_ body: String) throws -> Int { do {
        try requireDigits(body, -1, "Luhn")
        let d = digitValues(body)
        let len = d.count
        var sum = 0
        for n in 1...len {
            var x = d[len - n]
            if n % 2 == 1 {
                x *= 2
                if x > 9 { x -= 9 }
            }
            sum += x
        }
        return (10 - sum % 10) % 10
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, [body])
        }
    }

    /// Luhn で正しいか（2 桁以上）
    public static func isValidLuhn(_ s: String?) -> Bool {
        guard let s = s, isAsciiDigits(s, -1) else { return false }
        let d = digitValues(s)
        if d.count < 2 { return false }
        return (try? luhnCheckDigit(String(s.prefix(d.count - 1)))) == d[d.count - 1]
    }

    // ---- 正規化 ---------------------------------------------------------------

    /// 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く
    public static func normalize(_ s: String) -> String {
        var out: [UInt32] = []
        for var c in codePoints(s) {
            switch c {
            case 0x20, 0x3000, 0x2D, 0x2010, 0x2212, 0x30FC, 0xFF0D, 0x2015:
                continue // 空白・- ‐ − ー － ―
            default:
                break
            }
            if (c >= 0xFF10 && c <= 0xFF19) || (c >= 0xFF21 && c <= 0xFF3A) || (c >= 0xFF41 && c <= 0xFF5A) {
                c -= 0xFEE0
            }
            out.append(c)
        }
        return string(fromCodePoints: out)
    }

    // ---- 内部 -----------------------------------------------------------------

    private static func requireDigits(_ s: String, _ len: Int, _ what: String) throws {
        if !isAsciiDigits(s, len) {
            throw HikariKitNumberError("\(what)は半角数字\(len >= 0 ? "\(len) 桁" : "")で指定してください", errorCode: NumberErrorCodes.badDigits)
        }
    }
}
