// 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
// 表（幅・互換・旧字体・法人格・カナ）は NayoseTables に埋め込んである。Foundation は使わない。
// 文字は Unicode スカラー（コードポイント）の配列で扱い、Swift の String の正規化・比較には頼らない。

/// 名寄せ（正規化）。
public enum Nayose {

    /// 英数字・記号は半角、カナは全角にそろえる
    public static let width = 1
    /// 囲み文字・単位記号・互換漢字などを分解する
    public static let compat = 2
    /// 旧字体・異体字を標準の字にする
    public static let kanji = 4
    /// 空白を取り除く
    public static let space = 8
    /// 英字を大文字にそろえる
    public static let `case` = 16
    /// ハイフン・長音・ダッシュの類を 1 種類にそろえる
    public static let hyphen = 32
    /// 中黒・読点・括弧などの区切り記号を取り除く
    public static let symbol = 64
    /// カナのゆれを吸収する
    public static let kanaLoose = 128
    /// width | compat | kanji | space | case | hyphen
    public static let standard = 63
    /// 全部
    public static let loose = 255

    /// corpMode：法人格はそのまま
    public static let corpKeep = 0
    /// corpMode：法人格を取り除く
    public static let corpRemove = 1
    /// corpMode：法人格を正式名に統一する
    public static let corpUnify = 2

    // MARK: - 表

    private struct Corp {
        let text: [UInt32]
        let id: Int
        let pos: UInt8 // A 前後 / F 前だけ / B 後ろだけ
    }

    private final class Data {
        var compatMap: [UInt32: [UInt32]] = [:]
        var wideMap: [UInt32: UInt32] = [:]
        var narrowMap: [UInt32: UInt32] = [:]
        var composeMap: [UInt64: UInt32] = [:]
        var kanjiMap: [UInt32: UInt32] = [:]
        var kanaFirst: [UInt32: UInt32] = [:]
        var kanaSmall: [UInt32: UInt32] = [:]
        var kanaVoice: [UInt32: UInt32] = [:]
        var corpFormal: [Int: [UInt32]] = [:]
        var corpVariants: [Corp] = []
        let symbols: Set<UInt32>
        let hyphens: Set<UInt32>
        let spaces: Set<UInt32>

        init() {
            symbols = Set(Nayose.cps("・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》"))
            hyphens = [0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63]
            var sp: Set<UInt32> = [0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000]
            for c in UInt32(0x2000)...UInt32(0x200A) { sp.insert(c) }
            spaces = sp

            for chunk in NayoseTables.compat {
                for f in Data.fields(chunk) {
                    let cp = Nayose.hex(f[0])
                    let to = Nayose.hexList(f[2])
                    switch f[1] {
                    case "wide": wideMap[cp] = to[0]
                    case "narrow": narrowMap[cp] = to[0]
                    case "compose": composeMap[(UInt64(to[0]) << 32) | UInt64(to[1])] = cp
                    default: compatMap[cp] = to
                    }
                }
            }
            for chunk in NayoseTables.kanji {
                for f in Data.fields(chunk) { kanjiMap[Nayose.hex(f[0])] = Nayose.hex(f[1]) }
            }
            for chunk in NayoseTables.kana {
                for f in Data.fields(chunk) {
                    let from = Nayose.hex(f[1])
                    let to = Nayose.hex(f[2])
                    switch f[0] {
                    case "first": kanaFirst[from] = to
                    case "small": kanaSmall[from] = to
                    default: kanaVoice[from] = to
                    }
                }
            }
            var raw: [([UInt32], Int, UInt8)] = []
            for chunk in NayoseTables.corp {
                for f in Data.fields(chunk) {
                    let id = Int(f[0])!
                    let formal = Nayose.hexList(f[1])
                    corpFormal[id] = formal
                    raw.append((formal, id, 65))
                    if !f[2].isEmpty {
                        for sh in f[2].split(separator: "|", omittingEmptySubsequences: false) {
                            raw.append((Nayose.wrap(0x28, Nayose.hexList(String(sh)), 0x29), id, 65))
                        }
                    }
                    if !f[3].isEmpty {
                        let z = Nayose.hexList(f[3])
                        raw.append((Nayose.wrap(nil, z, 0x29), id, 70))
                        raw.append((Nayose.wrap(0x28, z, nil), id, 66))
                    }
                }
            }
            // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）。表を読み終えてから作る
            let tmp = self
            for (t, id, pos) in raw {
                corpVariants.append(Corp(text: Nayose.normalizeCps(t, compat | width | kanji, tmp), id: id, pos: pos))
            }
        }

        static func fields(_ chunk: String) -> [[String]] {
            chunk.split(separator: "\n", omittingEmptySubsequences: true).map { line in
                line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            }
        }
    }

    private static let data = Data()

    // MARK: - 部品

    private static func cps(_ s: String) -> [UInt32] {
        s.unicodeScalars.map { $0.value }
    }

    private static func str(_ cps: [UInt32]) -> String {
        var v = String.UnicodeScalarView()
        for c in cps {
            if let u = Unicode.Scalar(c) { v.append(u) }
        }
        return String(v)
    }

    private static func hex(_ s: String) -> UInt32 {
        UInt32(s, radix: 16)!
    }

    private static func hexList(_ s: String) -> [UInt32] {
        s.split(separator: " ").map { hex(String($0)) }
    }

    /// 前後に 1 文字ずつ付ける（nil なら付けない）
    private static func wrap(_ before: UInt32?, _ mid: [UInt32], _ after: UInt32?) -> [UInt32] {
        var r: [UInt32] = []
        if let b = before { r.append(b) }
        r.append(contentsOf: mid)
        if let a = after { r.append(a) }
        return r
    }

    private static func checkFlags(_ flags: Int) throws {
        if flags < 0 || flags > 255 { throw HikariKitNayoseError("flags は 0〜255", errorCode: NayoseErrorCodes.badFlags) }
    }

    private static func isKana(_ c: UInt32) -> Bool {
        (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA)
            || (c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F)
    }

    private static func isKanji(_ c: UInt32) -> Bool {
        (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF)
            || (c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005
    }

    // MARK: - normalize_text

    private static func compatStep(_ input: [UInt32], _ d: Data) -> [UInt32] {
        var out: [UInt32] = []
        out.reserveCapacity(input.count)
        for c in input {
            if let to = d.compatMap[c] { out.append(contentsOf: to) } else { out.append(c) }
        }
        return out
    }

    private static func widthStep(_ input: [UInt32], _ d: Data) -> [UInt32] {
        var out: [UInt32] = []
        out.reserveCapacity(input.count)
        for c in input {
            if let w = d.wideMap[c] {
                out.append(w)
                continue
            }
            guard let m = d.narrowMap[c] else {
                out.append(c)
                continue
            }
            if c == 0xFF9E || c == 0xFF9F, let last = out.last {
                let mark: UInt64 = c == 0xFF9E ? 0x3099 : 0x309A
                if let comp = d.composeMap[(UInt64(last) << 32) | mark] {
                    out[out.count - 1] = comp
                    continue
                }
            }
            out.append(m)
        }
        return out
    }

    private static func kanjiStep(_ input: [UInt32], _ d: Data) -> [UInt32] {
        input.map { d.kanjiMap[$0] ?? $0 }
    }

    private static func hyphenStep(_ input: [UInt32], _ d: Data) -> [UInt32] {
        var out: [UInt32] = []
        out.reserveCapacity(input.count)
        for c in input {
            if d.hyphens.contains(c) {
                if let last = out.last, isKana(last) { out.append(0x30FC) } else { out.append(0x2D) }
            } else {
                out.append(c)
            }
        }
        return out
    }

    private static func looseOne(_ c0: UInt32, _ d: Data) -> UInt32 {
        var c = c0
        let hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E
        if hira { c += 0x60 }
        if let v = d.kanaFirst[c] { c = v }
        if let v = d.kanaSmall[c] { c = v }
        if let v = d.kanaVoice[c] { c = v }
        if hira { c -= 0x60 }
        return c
    }

    private static func looseStep(_ input: [UInt32], _ d: Data) -> [UInt32] {
        var out: [UInt32] = []
        out.reserveCapacity(input.count)
        for c in input {
            if c == 0x30FC || (c >= 0x3099 && c <= 0x309C) { continue }
            out.append(looseOne(c, d))
        }
        return out
    }

    private static func upperStep(_ input: [UInt32]) -> [UInt32] {
        input.map { c in
            ((c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A)) ? c - 0x20 : c
        }
    }

    private static func normalizeCps(_ input: [UInt32], _ flags: Int, _ d: Data) -> [UInt32] {
        var t = input
        if flags & compat != 0 { t = compatStep(t, d) }
        if flags & width != 0 { t = widthStep(t, d) }
        if flags & kanji != 0 { t = kanjiStep(t, d) }
        if flags & hyphen != 0 { t = hyphenStep(t, d) }
        if flags & kanaLoose != 0 { t = looseStep(t, d) }
        if flags & symbol != 0 { t = t.filter { !d.symbols.contains($0) } }
        if flags & space != 0 { t = t.filter { !d.spaces.contains($0) } }
        if flags & `case` != 0 { t = upperStep(t) }
        return t
    }

    private static func normalizeCps(_ input: [UInt32], _ flags: Int) -> [UInt32] {
        normalizeCps(input, flags, data)
    }

    /// 汎用のそろえ。順番は compat → width → kanji → hyphen → kanaLoose → symbol → space → case。
    ///
    /// - Throws: `HikariKitNayoseError`（flags が 0〜255 でないとき）
    public static func normalizeText(_ s: String, flags: Int) throws -> String { do {
        try checkFlags(flags)
        return str(normalizeCps(cps(s), flags))
        } catch let lookError {
            throw lookAt(lookError, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_TEXT, [s, flags])
        }
    }

    /// 旧字体・異体字を標準の字に置き換えるだけ
    public static func standardKanji(_ s: String) -> String {
        str(kanjiStep(cps(s), data))
    }

    private static func trim(_ input: [UInt32]) -> [UInt32] {
        var a = 0
        var b = input.count
        while a < b && data.spaces.contains(input[a]) { a += 1 }
        while b > a && data.spaces.contains(input[b - 1]) { b -= 1 }
        return Array(input[a..<b])
    }

    // MARK: - 会社・法人

    /// 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。
    public static func companyParts(_ s: String) -> CompanyParts {
        let d = trim(normalizeCps(cps(s), compat | width | kanji))
        var bestLen = -1
        var bestId = 0
        for v in data.corpVariants where v.pos == 65 || v.pos == 70 {
            if d.starts(with: v.text) && (v.text.count > bestLen || (v.text.count == bestLen && v.id < bestId)) {
                bestLen = v.text.count
                bestId = v.id
            }
        }
        if bestLen >= 0 {
            return CompanyParts(type: bestId, position: CompanyParts.positionFront,
                                body: str(trim(Array(d[bestLen...]))))
        }
        for v in data.corpVariants where v.pos == 65 || v.pos == 66 {
            if d.count >= v.text.count && Array(d[(d.count - v.text.count)...]) == v.text
                && (v.text.count > bestLen || (v.text.count == bestLen && v.id < bestId)) {
                bestLen = v.text.count
                bestId = v.id
            }
        }
        if bestLen >= 0 {
            return CompanyParts(type: bestId, position: CompanyParts.positionBack,
                                body: str(trim(Array(d[..<(d.count - bestLen)]))))
        }
        return CompanyParts(type: 0, position: CompanyParts.positionNone, body: str(d))
    }

    /// 会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
    /// （flags に含まれていなくても本体に反映される）。
    ///
    /// - Parameter corpMode: 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）
    /// - Throws: `HikariKitNayoseError`（flags・corpMode が範囲外のとき）
    public static func normalizeCompany(_ s: String, flags: Int, corpMode: Int) throws -> String { do {
        try checkFlags(flags)
        if corpMode < 0 || corpMode > 2 { throw HikariKitNayoseError("corp_mode は 0〜2", errorCode: ComErrorCodes.badEnum) }
        if corpMode == corpKeep { return try normalizeText(s, flags: flags) }
        let p = companyParts(s)
        var body = p.body
        if corpMode == corpUnify && p.type != 0, let formal = data.corpFormal[p.type] {
            let f = str(formal)
            body = p.position == CompanyParts.positionFront ? f + body : body + f
        }
        return try normalizeText(body, flags: flags)
        } catch let lookError {
            throw lookAt(lookError, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_COMPANY, [s, flags, corpMode])
        }
    }

    // MARK: - 個人・カナ・住所

    /// 個人の氏名のそろえ。前後の空白を取り除いてから `normalizeText`。
    public static func normalizePerson(_ s: String, flags: Int) throws -> String { do {
        try checkFlags(flags)
        return str(normalizeCps(trim(cps(s)), flags))
        } catch let lookError {
            throw lookAt(lookError, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_PERSON, [s, flags])
        }
    }

    /// 読みのカナのそろえ。ひらがな→カタカナを行い、width を必ず付けて `normalizeText`。
    public static func normalizeKana(_ s: String, flags: Int) throws -> String { do {
        try checkFlags(flags)
        let t = cps(s).map { c -> UInt32 in
            ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) ? c + 0x60 : c
        }
        return str(normalizeCps(t, flags | width))
        } catch let lookError {
            throw lookAt(lookError, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_KANA, [s, flags])
        }
    }

    private static let kNums: [UInt32] = cps("〇一二三四五六七八九十百千")
    private static let kDigits: [UInt32] = cps("〇一二三四五六七八九")

    private static func isKNum(_ c: UInt32) -> Bool { kNums.contains(c) }

    private static func isDigit(_ c: UInt32) -> Bool { c >= 0x30 && c <= 0x39 }

    private static func has(_ t: [UInt32], _ i: Int, _ lit: String) -> Bool {
        let l = cps(lit)
        if i + l.count > t.count { return false }
        for k in 0..<l.count where t[i + k] != l[k] { return false }
        return true
    }

    private static func kunit(_ c: UInt32) -> Int {
        c == 0x5341 ? 10 : c == 0x767E ? 100 : c == 0x5343 ? 1000 : 0 // 十 百 千
    }

    /// 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ nil。
    private static func kanjiNumber(_ t: [UInt32], _ from: Int, _ to: Int) -> [UInt32]? {
        var pos = false
        for i in from..<to where kunit(t[i]) != 0 { pos = true }
        if !pos {
            var r: [UInt32] = []
            for i in from..<to { r.append(0x30 + UInt32(kDigits.firstIndex(of: t[i])!)) }
            return r
        }
        var total = 0
        var cur = -1
        var last = 10000
        for i in from..<to {
            let c = t[i]
            let u = kunit(c)
            if u == 0 {
                if cur != -1 { return nil }
                cur = kDigits.firstIndex(of: c)!
            } else {
                if u >= last { return nil }
                total += (cur == -1 ? 1 : cur) * u
                cur = -1
                last = u
            }
        }
        if cur != -1 { total += cur }
        return cps(String(total))
    }

    private static func afterHyphen(_ out: [UInt32]) -> Bool {
        var k = out.count
        while k > 0 && isDigit(out[k - 1]) { k -= 1 }
        return k > 0 && out[k - 1] == 0x2D
    }

    private static func isNoChar(_ c: UInt32) -> Bool { c == 0x306E || c == 0x30CE || c == 0x4E4B } // の ノ 之

    private static func addressRules(_ input: [UInt32]) -> [UInt32] {
        // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        var t = input
        var out: [UInt32] = []
        var i = 0
        while i < t.count {
            if isKNum(t[i]) {
                var j = i
                while j < t.count && isKNum(t[j]) { j += 1 }
                var conv: [UInt32]? = nil
                let n = out.count
                let afterNo = n >= 2 && isNoChar(out[n - 1])
                    && (out[n - 2] == 0x756A // 番
                        || (n >= 3 && out[n - 3] == 0x4E01 && out[n - 2] == 0x76EE) // 丁目
                        || (n >= 3 && out[n - 3] == 0x756A && out[n - 2] == 0x5730)) // 番地
                if afterNo {
                    conv = kanjiNumber(t, i, j)
                } else if has(t, j, "丁目") || has(t, j, "番地") || has(t, j, "号") || has(t, j, "階") {
                    conv = kanjiNumber(t, i, j)
                } else if has(t, j, "番") && !(j - i == 1 && t[i] == 0x5341) {
                    if j + 1 < t.count && (isDigit(t[j + 1]) || isKNum(t[j + 1])) {
                        conv = kanjiNumber(t, i, j)
                    }
                }
                if let cv = conv { out.append(contentsOf: cv) } else { out.append(contentsOf: t[i..<j]) }
                i = j
            } else {
                out.append(t[i])
                i += 1
            }
        }
        t = out
        // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        out = []
        i = 0
        while i < t.count {
            let c = t[i]
            if i > 0 && isDigit(t[i - 1]) {
                var unit: String? = nil
                if has(t, i, "丁目") { unit = "丁目" } else if has(t, i, "番地") { unit = "番地" } else if has(t, i, "番") { unit = "番" }
                if let u = unit {
                    let k = i + u.unicodeScalars.count
                    if k < t.count && isDigit(t[k]) {
                        out.append(0x2D)
                        i = k
                        continue
                    }
                    if k + 1 < t.count && isNoChar(t[k]) && isDigit(t[k + 1]) {
                        out.append(0x2D)
                        i = k + 1
                        continue
                    }
                }
                if isNoChar(c) && i + 1 < t.count && isDigit(t[i + 1]) {
                    out.append(0x2D)
                    i += 1
                    continue
                }
                if c == 0x53F7 && (i + 1 == t.count || (t[i + 1] != 0x5BA4 && afterHyphen(out))) { // 号 室
                    i += 1
                    continue
                }
            }
            out.append(c)
            i += 1
        }
        t = out
        // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        out = []
        for i in 0..<t.count {
            let c = t[i]
            let prevK = i > 0 && isKanji(t[i - 1])
            let nextK = i + 1 < t.count && isKanji(t[i + 1])
            if c == 0x30F6 || c == 0x3096 { // ヶ ゖ
                out.append(0x30B1) // ケ
            } else if c == 0x304C && prevK && nextK { // が
                out.append(0x30B1)
            } else if isNoChar(c) && prevK && nextK {
                out.append(0x30CE) // ノ
            } else {
                out.append(c)
            }
        }
        return out
    }

    /// 住所のそろえ。compat・width・hyphen を必ず付けて `normalizeText` し、漢数字・丁目番地号・ヶ・ノ をそろえる。
    public static func normalizeAddress(_ s: String, flags: Int) throws -> String { do {
        try checkFlags(flags)
        return str(addressRules(normalizeCps(cps(s), flags | width | compat | hyphen)))
        } catch let lookError {
            throw lookAt(lookError, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_ADDRESS, [s, flags])
        }
    }
}
