// 小数の文字列（12.345・-0.5）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
// 書き方は -?[0-9]+(\.[0-9]+)?（ASCII の数字だけ。+・.5・5.・指数・全角・桁区切りは不可）。

extension Bz {
    /// 小数の文字列を (負か, 整数部, 小数部) に分ける（バイト列）。形の誤りは nil
    static func splitDecimal(_ s: String) -> (Bool, [UInt8], [UInt8])? {
        var body = Array(s.utf8)
        var neg = false
        if body.first == 0x2D {
            neg = true
            body.removeFirst()
        }
        var ip = body
        var fp: [UInt8] = []
        if let i = body.firstIndex(of: 0x2E) {
            fp = Array(body[(i + 1)...])
            ip = Array(body[..<i])
            if !isAsciiDigits(fp) { return nil }
        }
        if !isAsciiDigits(ip) { return nil }
        return (neg, ip, fp)
    }

    /// 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。-1.50 → (-150, 2)。形の誤りは !INVALID@location
    public static func parseDecimalParts(_ s: String, location: String? = nil) throws -> (Big, Int) {
        guard let (neg, ip, fp) = splitDecimal(s) else { throw BizError.invalid(at: location, "小数ではありません", errorCode: BizcoreErrorCodes.notDecimal) }
        let v = Big.parseDigits(ip + fp) ?? .zero
        return (neg ? v.negated : v, fp.count)
    }

    /// 小数の文字列を 10^scale 倍の整数（多倍長）にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
    /// 整数部（先頭の 0 を除く）が maxIntDigits（0 は無制限）桁を超えるときは !INVALID@location
    public static func parseDecimalBig(_ s: String, scale: Int, allowNeg: Bool = false, location: String? = nil,
                                       maxIntDigits: Int = 0, satDigits: Int = 0) throws -> Big {
        guard let (neg, ip, fp) = splitDecimal(s), !(neg && !allowNeg) else {
            throw BizError.invalid(at: location, "小数ではありません", errorCode: BizcoreErrorCodes.notDecimal)
        }
        if fp.count > scale { throw BizError.invalid(at: location, "小数点以下の桁が多すぎます", errorCode: BizcoreErrorCodes.tooManyDecimals) }
        if maxIntDigits > 0 {
            var k = 0
            while k < ip.count && ip[k] == 0x30 { k += 1 }
            if ip.count - k > maxIntDigits { throw BizError.invalid(at: location, "桁が多すぎます", errorCode: BizcoreErrorCodes.tooManyIntDigits) }
        }
        let digits = ip + fp + [UInt8](repeating: 0x30, count: scale - fp.count)
        if satDigits > 0 {
            // 呼び出し側が「上限との比較だけ」に使う値は、有効桁が satDigits を超えたら計算せず 10^satDigits（十分大きい値）で代える。
            // 上限はどれも 10^satDigits より小さいので、比較の結果（範囲の外）は変わらない
            var k = 0
            while k < digits.count && digits[k] == 0x30 { k += 1 }
            if digits.count - k > satDigits {
                let sat = Big.pow10(satDigits)
                return neg ? sat.negated : sat
            }
        }
        let v = Big.parseDigits(digits) ?? .zero
        return neg ? v.negated : v
    }

    /// 小数の文字列を 10^scale 倍の整数にする。64 ビットに入らなければ !INVALID@location
    public static func parseDecimal(_ s: String, scale: Int, allowNeg: Bool = false, location: String? = nil,
                                    maxIntDigits: Int = 0) throws -> Int {
        // Int（64 ビット）に入らない値は有効桁が 19 を超えるものだけ。asInt の !INVALID と同じ答えを、計算せずに返す
        let v = try parseDecimalBig(s, scale: scale, allowNeg: allowNeg, location: location, maxIntDigits: maxIntDigits, satDigits: 20)
        guard let i = v.asInt else { throw BizError.invalid(at: location, "桁が多すぎます", errorCode: BizcoreErrorCodes.tooManyIntDigits) }
        return i
    }

    /// すぐあとで上限と比べる値の読み取り。負は受けない。Int に入らない値は Int.max にして返す
    /// （「桁が多すぎます」ではなく、呼ぶ側の範囲の外のエラーにするため。上限はどれも Int.max より小さいこと）
    public static func parseDecimalSat(_ s: String, scale: Int, location: String? = nil) throws -> Int {
        try parseDecimalBig(s, scale: scale, location: location, satDigits: 20).asInt ?? Int.max
    }

    /// 10^scale 倍の整数 v を小数の文字列にする。trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない
    public static func formatDecimal(_ v: Int, scale: Int, trim: Bool = false) -> String {
        formatDecimalBig(Big(v), scale: scale, trim: trim)
    }

    public static func formatDecimalBig(_ v: Big, scale: Int, trim: Bool = false) -> String {
        let a = v.abs
        var s: String
        if scale <= 0 {
            s = a.description
        } else {
            let (ip, fp) = a.quoRem(Big.pow10(scale))
            var f = fp.description
            f = String(repeating: "0", count: scale - f.utf8.count) + f
            if trim {
                var u = Array(f.utf8)
                while u.last == 0x30 { u.removeLast() }
                f = String(decoding: u, as: UTF8.self)
            }
            s = f.isEmpty ? ip.description : ip.description + "." + f
        }
        return (v.isNeg && !a.isZero) ? "-" + s : s
    }
}
