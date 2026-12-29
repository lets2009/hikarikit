/// 電話番号・郵便番号の整形。
///
/// 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
/// 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
/// （まだ使われていない番号の範囲など）はエラーにする。
public enum PhoneNumbers {

    /// 市外局番の先頭 → 市外局番の桁数（先頭の 0 を含む）
    private static let rules: [String: Int] = {
        var m: [String: Int] = [:]
        for r in PhoneAreaTable.rules.split(separator: ";") {
            let kv = r.split(separator: "=")
            if kv.count == 2, let n = Int(kv[1]) {
                m[String(kv[0])] = n
            }
        }
        return m
    }()

    /// 電話番号をハイフン区切りにする。
    ///
    /// - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
    ///   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
    /// - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
    /// - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
    /// - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
    ///
    /// 上のどれにも当たらないものは `HikariKitNumberError`。
    public static func formatPhone(_ s: String) throws -> String { do {
        guard let d = phoneDigits(s), d.first == "0" else { throw invalid(s, errorCode: NumberErrorCodes.cannotFormatPhone) }
        let b = Array(d.utf8)
        let n = b.count
        func sub(_ a: Int, _ e: Int) -> String { String(decoding: b[a..<e], as: UTF8.self) }
        if n == 11 && sub(0, 4) == "0800" {
            return sub(0, 4) + "-" + sub(4, 7) + "-" + sub(7, n)
        }
        if n == 11 {
            let p3 = sub(0, 3)
            if ["070", "080", "090", "060", "050", "020"].contains(p3) {
                return p3 + "-" + sub(3, 7) + "-" + sub(7, n)
            }
        }
        if n == 10 {
            let p4 = sub(0, 4)
            if ["0120", "0570", "0990", "0180"].contains(p4) {
                return p4 + "-" + sub(4, 7) + "-" + sub(7, n)
            }
            if b[1] != 0x30 {
                for k in stride(from: 6, through: 2, by: -1) {
                    if let len = rules[sub(0, k)] {
                        return sub(0, len) + "-" + sub(len, 6) + "-" + sub(6, n)
                    }
                }
            }
        }
        throw invalid(s, errorCode: NumberErrorCodes.cannotFormatPhone)
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_PHONE, [s])
        }
    }

    /// 電話番号として整形できれば true
    public static func isValidPhone(_ s: String?) -> Bool {
        guard let s = s else { return false }
        return (try? formatPhone(s)) != nil
    }

    /// 数字だけにする（+81 は 0 に）。使えない文字があれば nil
    private static func phoneDigits(_ s: String) -> String? {
        var sb = ""
        let ignorable = codePoints(" 　-‐−ー－―()（）.")
        for u in codePoints(s) {
            var c = u
            if c >= 0xFF10 && c <= 0xFF19 {
                c -= 0xFEE0
            } else if c == 0xFF0B { // ＋
                c = 0x2B
            }
            if (c >= 0x30 && c <= 0x39) || c == 0x2B {
                sb.unicodeScalars.append(Unicode.Scalar(c)!)
            } else if !ignorable.contains(c) {
                return nil
            }
        }
        var d = sb
        if d.hasPrefix("+81") {
            d = "0" + String(d.dropFirst(3))
        }
        return d.contains("+") ? nil : d
    }

    /// 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
    /// 7 桁でなければ `HikariKitNumberError`（実在するかは確かめない）。
    public static func formatPostalCode(_ s: String) throws -> String { do {
        var cps = codePoints(s)
        var a = 0
        var b = cps.count
        while a < b && (cps[a] == 0x20 || cps[a] == 0x3000) { a += 1 }
        while b > a && (cps[b - 1] == 0x20 || cps[b - 1] == 0x3000) { b -= 1 }
        cps = Array(cps[a..<b])
        if cps.first == 0x3012 { // 〒
            cps.removeFirst()
        }
        let t = CheckDigits.normalize(string(fromCodePoints: cps))
        if !isAsciiDigits(t, 7) { throw invalid(s, errorCode: NumberErrorCodes.cannotFormatPostal) }
        let u = Array(t.utf8)
        return String(decoding: u[0..<3], as: UTF8.self) + "-" + String(decoding: u[3..<7], as: UTF8.self)
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, [s])
        }
    }

    private static func invalid(_ s: String, errorCode: String) -> HikariKitNumberError {
        HikariKitNumberError("整形できない番号です", errorCode: errorCode)
    }
}
