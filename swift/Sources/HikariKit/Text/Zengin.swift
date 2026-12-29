/// 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
///
/// 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
/// 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
/// `ext` を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
///
/// - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
/// - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
/// - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
/// - それ以外の文字（漢字・、 。 , & など）は `HikariKitTextError`。位置は `index` で分かる。
public enum Zengin {

    private static let smallFull = codePoints("ァィゥェォッャュョヮヵヶヰヱ")
    private static let largeFull = codePoints("アイウエオツヤユヨワカケイエ")
    private static let smallHalf = codePoints("ｧｨｩｪｫｯｬｭｮ")
    private static let largeHalf = codePoints("ｱｲｳｴｵﾂﾔﾕﾖ")
    private static let dashes = codePoints("ーｰ-‐‑–—―−")

    /// 全銀フォーマット用の半角カナにする
    public static func toZengin(_ s: String, ext: Bool = false) throws -> String { do {
        return try convert(s, ext: ext, offset: 0)
        } catch let lookError {
            throw lookAt(lookError, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN, [s, ext])
        }
    }

    /// 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す
    public static func toZenginBytes(_ s: String, ext: Bool = false) throws -> [UInt8] { do {
        let z = try toZengin(s, ext: ext)
        return z.unicodeScalars.map { u in
            let c = u.value
            return UInt8(truncatingIfNeeded: c < 0x80 ? c : c - 0xFF61 + 0xA1)
        }
        } catch let lookError {
            throw lookAt(lookError, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN_BYTES, [s, ext])
        }
    }

    static func convert(_ s: String, ext: Bool, offset: Int) throws -> String {
        var out: [UInt32] = []
        var idx = 0
        for orig in codePoints(s) {
            defer { idx += 1 }
            var c = orig
            if c >= 0xFF01 && c <= 0xFF5E {
                c -= 0xFEE0
            } else if c == 0x3000 {
                c = 0x20
            }
            if c >= 0x61 && c <= 0x7A {
                c -= 0x20
            }
            c = Kana.hiraToKata(c)
            if dashes.contains(c) {
                out.append(0x2D)
                continue
            }
            if c == 0x30FB || c == 0xFF65 {
                out.append(0x2E)
                continue
            }
            if c == 0x5C || c == 0xA5 || c == 0xFFE5 {
                if !ext { throw invalid(offset + idx, c) }
                out.append(0x5C)
                continue
            }
            if c == 0x300C {
                c = 0xFF62
            } else if c == 0x300D {
                c = 0xFF63
            }
            // 全角カナ: 大きい字にしてから半角へ
            var seq: [UInt32]
            if c == 0x30F8 {
                seq = [0xFF72, Kana.halfDakuten] // ヸ → ｲﾞ
            } else if c == 0x30F9 {
                seq = [0xFF74, Kana.halfDakuten] // ヹ → ｴﾞ
            } else {
                if let k = smallFull.firstIndex(of: c) {
                    c = largeFull[k]
                }
                seq = Kana.halfKana(c) ?? [c]
            }
            for var x in seq {
                if let k = smallHalf.firstIndex(of: x) {
                    x = largeHalf[k]
                }
                if !allowed(x, ext) { throw invalid(offset + idx, c) }
                out.append(x)
            }
        }
        return string(fromCodePoints: out)
    }

    private static func allowed(_ x: UInt32, _ ext: Bool) -> Bool {
        if (x >= 0x30 && x <= 0x39) || (x >= 0x41 && x <= 0x5A) { return true }
        if x == 0x20 || x == 0x28 || x == 0x29 || x == 0x2D || x == 0x2E { return true }
        if x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70 {
            return true // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
        }
        return ext && (x == 0x5C || x == 0x2F || x == 0xFF62 || x == 0xFF63)
    }

    private static func invalid(_ index: Int, _ c: UInt32) -> HikariKitTextError {
        HikariKitTextError(index: index,
                        message: "全銀フォーマットで使えない文字です: 位置 \(index) 「\(string(fromCodePoints: [c]))」", errorCode: TextErrorCodes.charNotZengin)
    }

    // ---- 口座名義の略語 --------------------------------------------------

    /// 略語の種類
    public enum Category {
        /// 法人略語（株式会社 → ｶ など）。かっこを付ける
        case corp
        /// 営業所略語（営業所 → ｴｲ など）。かっこを付ける
        case office
        /// 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
        case business
    }

    /// 略語表の 1 行
    public struct Abbreviation {
        public let category: Category
        /// 正式名称（漢字）
        public let name: String
        /// 略語（半角カナ）
        public let kana: String
    }

    private static let table: [(String, String, String)] = [
        ("C", "株式会社", "カ"), ("C", "有限会社", "ユ"), ("C", "合名会社", "メ"), ("C", "合資会社", "シ"),
        ("C", "合同会社", "ド"), ("C", "医療法人", "イ"), ("C", "医療法人社団", "イ"), ("C", "医療法人財団", "イ"),
        ("C", "社会医療法人", "イ"), ("C", "財団法人", "ザイ"), ("C", "一般財団法人", "ザイ"),
        ("C", "公益財団法人", "ザイ"), ("C", "社団法人", "シヤ"), ("C", "一般社団法人", "シヤ"),
        ("C", "公益社団法人", "シヤ"), ("C", "宗教法人", "シユウ"), ("C", "学校法人", "ガク"),
        ("C", "社会福祉法人", "フク"), ("C", "更生保護法人", "ホゴ"), ("C", "相互会社", "ソ"),
        ("C", "特定非営利活動法人", "トクヒ"), ("C", "独立行政法人", "ドク"), ("C", "地方独立行政法人", "チドク"),
        ("C", "中期目標管理法人", "モク"), ("C", "国立研究開発法人", "ケン"), ("C", "行政執行法人", "シツ"),
        ("C", "弁護士法人", "ベン"), ("C", "有限責任中間法人", "チユウ"), ("C", "無限責任中間法人", "チユウ"),
        ("C", "行政書士法人", "ギヨ"), ("C", "司法書士法人", "シホウ"), ("C", "税理士法人", "ゼイ"),
        ("C", "国立大学法人", "ダイ"), ("C", "公立大学法人", "ダイ"), ("C", "農事組合法人", "ノウ"),
        ("C", "管理組合法人", "カンリ"), ("C", "社会保険労務士法人", "ロウム"),
        ("O", "営業所", "エイ"), ("O", "出張所", "シユツ"),
        ("B", "連合会", "レン"), ("B", "共済組合", "キヨウサイ"), ("B", "協同組合", "キヨウクミ"),
        ("B", "生命保険", "セイメイ"), ("B", "海上火災保険", "カイジヨウ"), ("B", "火災海上保険", "カサイ"),
        ("B", "健康保険組合", "ケンポ"), ("B", "国民健康保険組合", "コクホ"),
        ("B", "国民健康保険団体連合会", "コクホレン"), ("B", "社会保険診療報酬支払基金", "シヤホ"),
        ("B", "厚生年金基金", "コウネン"), ("B", "従業員組合", "ジユウクミ"), ("B", "労働組合", "ロウクミ"),
        ("B", "生活協同組合", "セイキヨウ"), ("B", "食糧販売協同組合", "シヨクハンキヨウ"),
        ("B", "国家公務員共済組合連合会", "コクキヨウレン"), ("B", "農業協同組合連合会", "ノウキヨウレン"),
        ("B", "経済農業協同組合連合会", "ケイザイレン"), ("B", "共済農業協同組合連合会", "キヨウサイレン"),
        ("B", "漁業協同組合", "ギヨキヨウ"), ("B", "漁業協同組合連合会", "ギヨレン"),
        ("B", "公共職業安定所", "シヨクアン"), ("B", "社会福祉協議会", "シヤキヨウ"),
        ("B", "特別養護老人ホーム", "トクヨウ"), ("B", "有限責任事業組合", "ユウクミ"),
    ]

    private static let allAbbreviations: [Abbreviation] = table.map { r in
        let cat: Category = r.0 == "C" ? .corp : r.0 == "O" ? .office : .business
        // 略語のカナは全銀カナに直した形（表の値は変換できる字だけなので失敗しない）
        let kana = (try? convert(r.2, ext: false, offset: 0)) ?? r.2
        return Abbreviation(category: cat, name: r.1, kana: kana)
    }

    /// 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）。同じ長さは表の順
    private static let byLength: [(abbr: Abbreviation, cps: [UInt32])] = {
        let items = allAbbreviations.enumerated().map { (i: $0.offset, a: $0.element, cps: codePoints($0.element.name)) }
        return items.sorted { x, y in
            x.cps.count != y.cps.count ? x.cps.count > y.cps.count : x.i < y.i
        }.map { ($0.a, $0.cps) }
    }()

    /// 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）
    public static func abbreviations() -> [Abbreviation] {
        allAbbreviations
    }

    /// 正式名称（漢字）から略語を探す。無ければ nil
    public static func findAbbreviation(_ name: String) -> Abbreviation? {
        let target = codePoints(name)
        return allAbbreviations.first { codePoints($0.name) == target }
    }

    private static func isSpace(_ c: UInt32) -> Bool {
        c == 0x20 || c == 0x3000
    }

    /// 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
    ///
    ///     株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
    ///     ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
    ///
    /// 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
    /// 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら `HikariKitTextError`。
    /// 漢字の名称（商事 など）が残っていても `HikariKitTextError`（名称部分はカナで渡す）。
    public static func accountName(_ s: String, ext: Bool = false) throws -> String { do {
        let cps = codePoints(s)
        var start = 0
        var end = cps.count
        while start < end && isSpace(cps[start]) { start += 1 }
        while end > start && isSpace(cps[end - 1]) { end -= 1 }
        var out = ""
        var used: [Category] = []
        var bufStart = start
        var afterAbbrev = false
        var i = start
        while i < end {
            var hit: (abbr: Abbreviation, cps: [UInt32])?
            for a in byLength where matches(cps, i, end, a.cps) {
                hit = a
                break
            }
            guard let h = hit else {
                i += 1
                continue
            }
            if used.contains(h.abbr.category) {
                throw HikariKitTextError(index: i, message: "同じ種類の略語が 2 回あります: 位置 \(i) 「\(h.abbr.name)」", errorCode: TextErrorCodes.duplicateAbbreviation)
            }
            used.append(h.abbr.category)
            out += try textPart(cps, bufStart, i, afterAbbrev, true, ext)
            let len = h.cps.count
            let head = i == start
            let tail = i + len == end
            if h.abbr.category == .business {
                out += h.abbr.kana
            } else if head {
                out += h.abbr.kana + ")"
            } else if tail {
                out += "(" + h.abbr.kana
            } else {
                out += "(" + h.abbr.kana + ")"
            }
            i += len
            bufStart = i
            afterAbbrev = true
        }
        out += try textPart(cps, bufStart, end, afterAbbrev, false, ext)
        return out
        } catch let lookError {
            throw lookAt(lookError, TextErrorCodes.LOOK_ZENGIN_ACCOUNT_NAME, [s, ext])
        }
    }

    private static func matches(_ cps: [UInt32], _ at: Int, _ end: Int, _ w: [UInt32]) -> Bool {
        if at + w.count > end { return false }
        for k in 0..<w.count where cps[at + k] != w[k] { return false }
        return true
    }

    /// cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
    private static func textPart(_ cps: [UInt32], _ from0: Int, _ to0: Int,
                                 _ afterAbbrev: Bool, _ beforeAbbrev: Bool, _ ext: Bool) throws -> String {
        var from = from0
        var to = to0
        if afterAbbrev {
            while from < to && isSpace(cps[from]) { from += 1 }
        }
        if beforeAbbrev {
            while to > from && isSpace(cps[to - 1]) { to -= 1 }
        }
        return try convert(string(fromCodePoints: Array(cps[from..<to])), ext: ext, offset: from)
    }
}
