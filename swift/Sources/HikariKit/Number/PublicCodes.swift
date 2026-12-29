/// 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
///
/// `isValid*` は形式の検査だけ（実在するかは分からない）。不正な入力は false。
/// `*CheckDigit` は不正な入力に `HikariKitNumberError`。
public enum PublicCodes {

    private static let prefectures: [String] = [
        "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
        "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
        "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
        "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
        "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県",
    ]
    private static let schoolKinds: [UInt8] = Array("A1A2B1C1C2D1D2E1F1F2G1H1H2".utf8)

    // ---- 都道府県コード ---------------------------------------------------

    /// 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら nil
    public static func prefectureName(_ code: String) -> String? {
        if !isAsciiDigits(code, 2) { return nil }
        let d = digitValues(code)
        let n = d[0] * 10 + d[1]
        return n >= 1 && n <= 47 ? prefectures[n - 1] : nil
    }

    // ---- 全国地方公共団体コード -------------------------------------------

    /// 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。
    /// - Parameter body: 第 1〜5 桁
    public static func localGovernmentCodeCheckDigit(_ body: String) throws -> Int { do {
        if !isAsciiDigits(body, 5) {
            throw HikariKitNumberError("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", errorCode: NumberErrorCodes.badPublicCodeBody)
        }
        let w = [6, 5, 4, 3, 2]
        let d = digitValues(body)
        var sum = 0
        for i in 0..<5 { sum += d[i] * w[i] }
        return (11 - sum % 11) % 10
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, [body])
        }
    }

    /// 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
    public static func isValidLocalGovernmentCode(_ code: String?) -> Bool {
        guard let code = code, isAsciiDigits(code, 6) else { return false }
        let u = Array(code.utf8)
        if prefectureName(String(decoding: u[0..<2], as: UTF8.self)) == nil { return false }
        return (try? localGovernmentCodeCheckDigit(String(decoding: u[0..<5], as: UTF8.self))) == Int(u[5]) - 0x30
    }

    // ---- 学校コード -------------------------------------------------------

    /// 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
    /// 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
    /// - Parameter body: 先頭 12 桁（例 "B14821234567"）
    public static func schoolCodeCheckDigit(_ body: String) throws -> Int { do {
        let u = Array(body.utf8)
        if u.count != 12 || u[0] < 0x41 || u[0] > 0x48
            || !isAsciiDigits(String(decoding: u[1...], as: UTF8.self), 11) {
            throw HikariKitNumberError("学校コードの先頭 12 桁が不正です", errorCode: NumberErrorCodes.badPublicCodeBody)
        }
        return schoolCd(u, split: true)
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, [body])
        }
    }

    /// 学校コード（13 桁）として正しいか。
    /// - Parameter lenient: true なら「積の桁を足さない計算」の検査数字も正しいとする。
    ///   文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
    ///   false（既定）なら文部科学省の資料どおりの計算だけを正しいとする。
    public static func isValidSchoolCode(_ code: String?, lenient: Bool = false) -> Bool {
        guard let code = code else { return false }
        let u = Array(code.utf8)
        if u.count != 13 || !schoolBodyOk(Array(u[0..<12])) { return false }
        let c = u[12]
        if c < 0x30 || c > 0x39 { return false }
        let cd = Int(c) - 0x30
        return cd == schoolCd(u, split: true) || (lenient && cd == schoolCd(u, split: false))
    }

    /// 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
    private static func schoolBodyOk(_ b: [UInt8]) -> Bool {
        if b.count != 12 { return false }
        // 学校種の表の中の位置（偶数番目から始まる組だけ正しい）
        var k = -1
        for i in 0..<(schoolKinds.count - 1) where schoolKinds[i] == b[0] && schoolKinds[i + 1] == b[1] {
            k = i
            break
        }
        if k < 0 || k % 2 != 0 { return false }
        if prefectureName(String(decoding: b[2..<4], as: UTF8.self)) == nil { return false }
        let div = b[4]
        if div < 0x31 || div > 0x33 { return false }
        return isAsciiDigits(String(decoding: b[5..<12], as: UTF8.self), 7) && b[5] != 0x30
    }

    private static func schoolCd(_ code: [UInt8], split: Bool) -> Int {
        var digits = digitValues(pad(Int(code[0]) - 0x41 + 1, 2))
        digits.append(contentsOf: code[1..<12].map { Int($0) - 0x30 })
        var sum = 0
        for (i, v) in digits.enumerated() {
            let p = v * (i % 2 == 0 ? 1 : 2)
            sum += split ? p / 10 + p % 10 : p
        }
        return (10 - sum % 10) % 10
    }

    // ---- 保険者番号 -------------------------------------------------------

    /// 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
    /// - Parameter body: 検証番号を除いた 7 桁（国民健康保険は 5 桁）
    public static func insurerNumberCheckDigit(_ body: String) throws -> Int { do {
        if !isAsciiDigits(body, 7) && !isAsciiDigits(body, 5) {
            throw HikariKitNumberError("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", errorCode: NumberErrorCodes.badPublicCodeBody)
        }
        let d = digitValues(body)
        var sum = 0
        for n in 1...d.count {
            let p = d[d.count - n] * (n % 2 == 1 ? 2 : 1)
            sum += p / 10 + p % 10
        }
        return (10 - sum % 10) % 10
        } catch let lookError {
            throw lookAt(lookError, NumberErrorCodes.LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, [body])
        }
    }

    /// 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
    public static func isValidInsurerNumber(_ code: String?) -> Bool {
        guard let code = code, isAsciiDigits(code, 8) || isAsciiDigits(code, 6) else { return false }
        let u = Array(code.utf8)
        let body = String(decoding: u[0..<(u.count - 1)], as: UTF8.self)
        return (try? insurerNumberCheckDigit(body)) == Int(u[u.count - 1]) - 0x30
    }
}
