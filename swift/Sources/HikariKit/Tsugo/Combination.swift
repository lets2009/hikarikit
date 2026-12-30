/// 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。
public enum Combination {
    private static let amountMax = 1_000_000_000_000_000

    private static func isDigit(_ c: Unicode.Scalar) -> Bool { c.value >= 0x30 && c.value <= 0x39 }

    /// `0|[1-9][0-9]{0,maxExtra}`（allowZero のとき 0 も可）か `[1-9][0-9]{0,maxExtra}`
    private static func number(_ s: String, _ maxExtra: Int, zero: Bool) -> Int? {
        let u = Array(s.unicodeScalars)
        if zero && u.count == 1 && u[0].value == 0x30 { return 0 }
        if u.isEmpty || u.count > maxExtra + 1 || u[0].value < 0x31 || !u.allSatisfy(isDigit) { return nil }
        return Int(String(String.UnicodeScalarView(u)))
    }

    /// amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
    /// 見つからなければ空。spec が不正、金額が 0〜10^15 の外のときは HikariKitTsugoError。
    public static func find(_ amounts: [Int], _ target: Int, _ spec: String = "") throws -> [Int] { do {
        var mx = 5
        var tol = 0
        var limit = 1_000_000
        if !spec.isEmpty {
            var seenMax = false, seenTol = false, seenLimit = false
            var parts: [String] = []
            var cur = String.UnicodeScalarView()
            for c in spec.unicodeScalars {
                if c == ";" {
                    parts.append(String(cur))
                    cur = String.UnicodeScalarView()
                } else {
                    cur.append(c)
                }
            }
            parts.append(String(cur))
            for part in parts {
                let u = Array(part.unicodeScalars)
                guard let i = u.firstIndex(of: "=") else { throw HikariKitTsugoError("spec は 名前=値 を ; でつなぐ", errorCode: TsugoErrorCodes.specSyntax) }
                let name = Array(u[..<i]).map { $0.value }
                let v = String(String.UnicodeScalarView(u[(i + 1)...]))
                if name == [0x6D, 0x61, 0x78], !seenMax, let n = number(v, 2, zero: false) {
                    seenMax = true
                    mx = n
                } else if name == [0x74, 0x6F, 0x6C], !seenTol, let n = number(v, 14, zero: true) {
                    seenTol = true
                    tol = n
                } else if name == [0x6C, 0x69, 0x6D, 0x69, 0x74], !seenLimit, let n = number(v, 11, zero: false) {
                    seenLimit = true
                    limit = n
                } else {
                    throw HikariKitTsugoError("spec が不正です: \(part)", errorCode: TsugoErrorCodes.badFindSpec)
                }
            }
            if mx > 100 { throw HikariKitTsugoError("max は 1〜100", errorCode: TsugoErrorCodes.maxTooLarge) }
        }
        if target < 0 || target > amountMax { throw HikariKitTsugoError("金額は 0〜10^15", errorCode: TsugoErrorCodes.amountOutOfRange) }
        for a in amounts where a < 0 || a > amountMax { throw HikariKitTsugoError("金額は 0〜10^15", errorCode: TsugoErrorCodes.amountOutOfRange) }
        let n = amounts.count
        var examined = 0
        if n == 0 { return [] }
        for k in 1...min(mx, n) {
            var idx = Array(0..<k)
            while true {
                examined += 1
                var total = 0
                for i in idx { total += amounts[i] }
                if abs(total - target) <= tol { return idx.map { $0 + 1 } }
                if examined >= limit { return [] }
                var p = k - 1
                while p >= 0 && idx[p] == n - k + p { p -= 1 }
                if p < 0 { break }
                idx[p] += 1
                for q in (p + 1)..<max(k, p + 1) { idx[q] = idx[q - 1] + 1 }
            }
        }
        return []
        } catch let lookError {
            throw lookAt(lookError, TsugoErrorCodes.LOOK_COMBINATION_FIND, [amounts, target, spec])
        }
    }
}
