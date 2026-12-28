// 数の書き方（numtext）の共通の部品（内部用）。

enum NumtextCore {
    /// 金額（円）の絶対値はこの値未満
    static let amountLimit = 1_000_000_000_000_000
    /// 固定小数（整数）の絶対値はこの値未満
    static let fixedLimit = 1_000_000_000_000_000_000
    static let kanjiLimit = 10_000_000_000_000_000
    static let unitFactor = [1, 1000, 10000, 1_000_000, 10_000_000, 100_000_000]

    static func pow10(_ k: Int) -> Int {
        var r = 1
        for _ in 0..<k { r *= 10 }
        return r
    }

    static func checkEnum(_ v: Int, _ n: Int) throws {
        if v < 0 || v >= n { throw BizError.invalid("番号が不正です", errorCode: ComErrorCodes.badEnum) }
    }

    /// 全角の英数字を半角にし、U+2212（−）を - に、U+FFE5（￥）を U+00A5（¥）にする
    static func toHalf(_ s: String) -> Cps {
        cps(Bz.fullwidthAsciiToHalf(s)).map { c in
            if c.value == 0x2212 { return "-" }
            if c.value == 0xFFE5 { return Unicode.Scalar(0xA5)! }
            return c
        }
    }

    /// 3 桁ごとにカンマ（ASCII の数字だけの文字列）
    static func commas(_ digits: String) -> String {
        let d = Array(digits.utf8)
        let n = d.count
        if n <= 3 { return digits }
        var b: [UInt8] = []
        let pre = n % 3
        if pre > 0 { b.append(contentsOf: d[0..<pre]) }
        var i = pre
        while i < n {
            if !b.isEmpty { b.append(0x2C) }
            b.append(contentsOf: d[i..<(i + 3)])
            i += 3
        }
        return String(decoding: b, as: UTF8.self)
    }
}
