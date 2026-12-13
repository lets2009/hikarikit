// コードポイントの並び（Cps）の小さな部品。拡充の新しいモジュールの文字の処理に使う（内部用）。
// 文字の数え方は Unicode のコードポイント。String の == は正規等価なので使わない。

extension Array where Element == Unicode.Scalar {
    /// 部分列 sub が最初に現れる位置
    func find(_ sub: [Unicode.Scalar], from: Int = 0) -> Int? {
        if sub.isEmpty { return from <= count ? from : nil }
        if count < sub.count { return nil }
        var i = from
        let last = count - sub.count
        while i <= last {
            if self[i] == sub[0] {
                var ok = true
                var k = 1
                while k < sub.count {
                    if self[i + k] != sub[k] { ok = false; break }
                    k += 1
                }
                if ok { return i }
            }
            i += 1
        }
        return nil
    }

    func contains(seq sub: [Unicode.Scalar]) -> Bool { find(sub) != nil }

    /// Python の str.partition: (前, 区切り, 後)。無ければ (全体, 空, 空)
    func partition(_ sep: [Unicode.Scalar]) -> ([Unicode.Scalar], [Unicode.Scalar], [Unicode.Scalar]) {
        guard let i = find(sep) else { return (self, [], []) }
        return (Array(self[0..<i]), sep, Array(self[(i + sep.count)...]))
    }

    func startsWith(_ p: [Unicode.Scalar]) -> Bool {
        count >= p.count && (0..<p.count).allSatisfy { self[$0] == p[$0] }
    }

    func endsWith(_ p: [Unicode.Scalar]) -> Bool {
        count >= p.count && (0..<p.count).allSatisfy { self[count - p.count + $0] == p[$0] }
    }

    /// 区切りで分ける（Python の str.split(sep)。空の要素も残す）
    func splitBy(_ sep: [Unicode.Scalar]) -> [[Unicode.Scalar]] {
        var out: [[Unicode.Scalar]] = []
        var start = 0
        while let i = find(sep, from: start) {
            out.append(Array(self[start..<i]))
            start = i + sep.count
        }
        out.append(Array(self[start...]))
        return out
    }

    /// 空でなく ASCII の 0〜9 だけか
    var isAsciiDigits: Bool { !isEmpty && allSatisfy { $0.value >= 0x30 && $0.value <= 0x39 } }

    /// ASCII の数字だけの並びの値（呼ぶ側が isAsciiDigits を確かめてから。18 桁以内の前提）
    var atoi: Int {
        var n = 0
        for c in self { n = n &* 10 &+ Int(c.value &- 0x30) }
        return n
    }
}

extension ArraySlice where Element == Unicode.Scalar {
    var isAsciiDigits: Bool { !isEmpty && allSatisfy { $0.value >= 0x30 && $0.value <= 0x39 } }
    var atoi: Int {
        var n = 0
        for c in self { n = n &* 10 &+ Int(c.value &- 0x30) }
        return n
    }
}

enum Txt {
    /// 左を 0 で埋める（符号なし）
    static func zpad(_ v: Int, _ width: Int) -> String {
        let s = String(v)
        return s.utf8.count >= width ? s : String(repeating: "0", count: width - s.utf8.count) + s
    }

    /// 前後の ' '・\t・\r・\n を取り除く
    static func stripWs(_ s: [Unicode.Scalar]) -> [Unicode.Scalar] {
        func ws(_ c: Unicode.Scalar) -> Bool { c == " " || c == "\t" || c == "\r" || c == "\n" }
        var a = 0
        var b = s.count
        while a < b && ws(s[a]) { a += 1 }
        while b > a && ws(s[b - 1]) { b -= 1 }
        return Array(s[a..<b])
    }
}

/// 文字列の UTF-8 のバイト列（コードポイント順の比べ・辞書のキーに使う。String の == は正規等価なので使わない）
typealias Key = [UInt8]

@inline(__always) func key(_ s: String) -> Key { Array(s.utf8) }

func keyStr(_ k: Key) -> String { String(decoding: k, as: UTF8.self) }

/// バイト列の辞書順で a < b（Rust の String・Vec<String> の Ord と同じ）
func keyLess(_ a: Key, _ b: Key) -> Bool { a.lexicographicallyPrecedes(b) }

/// キーの並び（Vec<String>）の辞書順
func keysLess(_ a: [Key], _ b: [Key]) -> Bool {
    for i in 0..<min(a.count, b.count) where a[i] != b[i] { return keyLess(a[i], b[i]) }
    return a.count < b.count
}
