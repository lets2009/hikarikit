/// CP932（Windows の Shift_JIS）で表せない文字の検出。
///
/// 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
/// 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
/// Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
/// `toCp932Safe(_:)` で化けない字に置き換えられる。
public enum Cp932 {

    /// U+0000〜U+FFFF の 65536 ビット（バイト i のビット j がコードポイント i*8+j）
    private static let bits: [UInt8] = decodeBase64(Cp932Table.bitsBase64)

    /// 化けやすい 7 文字と、その置き換え先
    private static let unsafeChars: [UInt32] = codePoints("〜−‖¢£¬—")
    private static let safeChars: [UInt32] = codePoints("～－∥￠￡￢―")

    /// そのコードポイントを CP932 で表せるか
    public static func isCp932Char(_ codePoint: Int) -> Bool {
        if codePoint < 0 || codePoint > 0xFFFF { return false }
        return (bits[codePoint >> 3] & (1 << UInt8(codePoint & 7))) != 0
    }

    /// 全部 CP932 で表せるなら true
    public static func isCp932(_ s: String) -> Bool {
        findNonCp932(s) < 0
    }

    /// CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1
    public static func findNonCp932(_ s: String) -> Int {
        var idx = 0
        for u in s.unicodeScalars {
            if !isCp932Char(Int(u.value)) { return idx }
            idx += 1
        }
        return -1
    }

    /// 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
    public static func toCp932Safe(_ s: String) -> String {
        var out: [UInt32] = []
        for c in codePoints(s) {
            if let k = unsafeChars.firstIndex(of: c) {
                out.append(safeChars[k])
            } else {
                out.append(c)
            }
        }
        return string(fromCodePoints: out)
    }

    /// 標準ライブラリだけで base64 を戻す（Foundation を使わない）
    private static func decodeBase64(_ s: String) -> [UInt8] {
        var out: [UInt8] = []
        out.reserveCapacity(s.utf8.count * 3 / 4)
        var acc: UInt32 = 0
        var nbits = 0
        for b in s.utf8 {
            var v: UInt32
            switch b {
            case 65...90: v = UInt32(b) - 65
            case 97...122: v = UInt32(b) - 97 + 26
            case 48...57: v = UInt32(b) - 48 + 52
            case 43: v = 62
            case 47: v = 63
            default: continue // = など
            }
            acc = (acc << 6) | v
            nbits += 6
            if nbits >= 8 {
                nbits -= 8
                out.append(UInt8((acc >> UInt32(nbits)) & 0xFF))
            }
        }
        return out
    }
}
