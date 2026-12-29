// エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用。公開しない）。
//
// 公開の関数の出入口で、`do { … } catch { throw lookAt(error, 指定, [引数, …]) }` と書く（引数の配列は catch の中だけで作る）。
// エラー番号から見る引数を選び、`（引数 taxable_income: 負の数）` を文の末尾に足す。エラーが起きないときは何もしない。
// 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
// 区分の番号・日数・桁数・年などは値を書く。指定の書き方は tools/error_look.py、書く形は docs/error-detail.md。
// 手本は Python 版の python/hikarikit/com_error_detail.py。
//
// Foundation は使わない。この部品は、どの分野（bizcore・dates など）の型も参照しない。分野の例外の型は、自分のファイルで `LookError` に従う。
/// エラーの型に「見る引数」を足す手がかり。番号・場所・文面を持つ型が従う（各分野が自分の例外の型に付ける）。
protocol LookError: Error {
    /// エラー番号（無ければ nil）
    var errorCode: String? { get }
    /// エラーの場所（`table:3` など。無ければ nil）
    var lookWhere: String? { get }
    /// 今の文（番号つき）
    var lookText: String { get }
    /// 文だけを替えた写し（種類・場所・番号は保つ）
    func lookRewritten(_ text: String) -> Error
}

extension LookError {
    var lookWhere: String? { nil }
}

/// 区分（列挙）。番号は宣言の順（正解表の番号）。値を持たない列挙に付ける（整数を持つ列挙は、その整数を番号にする）
protocol LookEnum {}

extension LookEnum {
    var lookNumber: Int {
        var v = self
        return withUnsafeBytes(of: &v) { b in b.isEmpty ? 0 : Int(b[0]) }
    }
}

/// 多倍長の整数など、`BinaryInteger` ではない整数の型が、10 進の文字列を返すための手がかり
protocol LookNumber {
    var lookDecimal: String { get }
}

private func lookInt(_ s: String, _ show: Bool) -> String {
    if show { return s }
    if s.hasPrefix("-") { return "負の数" }
    if s == "0" { return "0" }
    return "\(s.count) 桁の数"
}

/// 値の書き方。show が真なら値、偽なら形だけ。
func lookShape(_ value: Any?, _ show: Bool) -> String {
    guard let v = value else { return "値なし" }
    if let b = v as? Bool { return show ? (b ? "true" : "false") : "値" }
    if let i = v as? any BinaryInteger { return lookInt(String(describing: i), show) }
    if let n = v as? LookNumber { return lookInt(n.lookDecimal, show) }
    if let s = v as? String { return s.isEmpty ? "空の文字列" : "\(s.unicodeScalars.count) 文字" }
    if let s = v as? Substring { return s.isEmpty ? "空の文字列" : "\(s.unicodeScalars.count) 文字" }
    // 空の配列は [UInt8] にも見えるので、型そのものを比べる
    if type(of: v) == [UInt8].self, let b = v as? [UInt8] { return "\(b.count) バイト" }
    if type(of: v) == ArraySlice<UInt8>.self, let b = v as? ArraySlice<UInt8> { return "\(b.count) バイト" }
    if let e = v as? LookEnum { return String(e.lookNumber) }
    let m = Mirror(reflecting: v)
    if m.displayStyle == .optional {
        if let c = m.children.first { return lookShape(c.value, show) }
        return "値なし"
    }
    if let r = v as? any RawRepresentable, m.displayStyle == .enum { return lookShape(r.rawValue, show) }
    if m.displayStyle == .struct, m.children.contains(where: { $0.label == "year" }) { return "日付" }
    if let c = v as? any Collection { return "\(c.count) 件" }
    return "値"
}

/// 足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（`table:3` など）ならその 1 つにする。
func lookDetail(_ spec: String, _ code: String, _ args: [Any?], _ at: String?) -> String {
    guard let bar = spec.firstIndex(of: "|") else { return "" }
    let head = spec[spec.startIndex..<bar]
    var pos: Substring?
    for x in spec[spec.index(after: bar)...].split(separator: " ") {
        let kv = x.split(separator: "=", maxSplits: 1)
        if kv.count == 2 && kv[0] == code { pos = kv[1]; break }
    }
    guard let p = pos else { return "" }
    let names = head.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
    var idx = p.split(separator: ".").compactMap { Int($0) }
    func bare(_ n: String) -> String {
        var s = Substring(n)
        while let l = s.last, l == "=" || l == "-" { s = s.dropLast() }
        return String(s)
    }
    if let w = at {
        let first = w.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        let only = idx.filter { $0 < names.count && bare(names[$0]) == first }
        if !only.isEmpty { idx = only }
    }
    var out: [String] = []
    for i in idx where i < names.count {
        let n = names[i]
        if n.hasSuffix("-") {
            out.append(String(n.dropLast()))
        } else {
            let v: Any? = i < args.count ? args[i] : nil
            var name = Substring(n)
            while name.hasSuffix("=") { name = name.dropLast() }
            out.append("\(name): \(lookShape(v, n.hasSuffix("=")))")
        }
    }
    return "（引数 \(out.joined(separator: "、"))）"
}

/// 文を `（引数 ` の前で切る（Foundation を使わない）
private func lookCut(_ s: String) -> String {
    let key = Array("（引数 ")
    let cs = Array(s)
    var i = 0
    while i + key.count <= cs.count {
        if cs[i] == key[0] && Array(cs[i..<(i + key.count)]) == key { return String(cs[0..<i]) }
        i += 1
    }
    return s
}

/// 公開の関数の catch の中で呼ぶ。番号つきの例外なら、文の末尾に「見る引数」を付け直した写しを返す（それ以外はそのまま）。
/// 中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す。
func lookAt(_ e: Error, _ spec: String, _ args: [Any?]) -> Error {
    guard let le = e as? LookError, let code = le.errorCode else { return e }
    return le.lookRewritten(lookCut(le.lookText) + lookDetail(spec, code, args, le.lookWhere))
}
