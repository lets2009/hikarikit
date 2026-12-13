// 表（行 × 文字列の列）・一覧の引数の確かめと、文字（コードポイント）の小さな部品。

/// コードポイントの並び。String の == は正規等価（é と e＋結合文字が等しい）なので、文字の比べ・辞書のキーにはこちらを使う
typealias Cps = [Unicode.Scalar]

@inline(__always) func cps(_ s: String) -> Cps { Array(s.unicodeScalars) }

func str<S: Sequence>(_ c: S) -> String where S.Element == Unicode.Scalar {
    var v = String.UnicodeScalarView()
    v.append(contentsOf: c)
    return String(v)
}

/// コードポイントがそのまま同じか（正規等価にしない）
@inline(__always) func same(_ a: String, _ b: String) -> Bool { a.utf8.elementsEqual(b.utf8) }

/// コードポイント順（UTF-8 のバイト順と同じ）で a < b か
@inline(__always) func before(_ a: String, _ b: String) -> Bool { a.utf8.lexicographicallyPrecedes(b.utf8) }

extension Bz {
    /// 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる
    public static func needColumns(_ rows: [[String]], _ ncols: [Int]) throws {
        for r in rows where !ncols.contains(r.count) {
            throw BizError.shape("表の列の数が違います")
        }
    }

    public static func needColumns(_ rows: [[String]], _ n: Int) throws { try needColumns(rows, [n]) }

    /// 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）
    public static func fullwidthAsciiToHalf(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            if c.value >= 0xFF01 && c.value <= 0xFF5E {
                out.append(Unicode.Scalar(c.value - 0xFEE0)!)
            } else if c.value == 0x3000 {
                out.append(" ")
            } else {
                out.append(c)
            }
        }
        return String(out)
    }
}
