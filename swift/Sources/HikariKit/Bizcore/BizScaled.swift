// 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う。
// Python 版の bizcore.scaled に対応）。
//
// 小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
// 途中の計算は 64 ビットを超えてよい（Big で計算する）。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。

extension Bz {
    /// 一覧の長さ・表の行数の上限
    public static let nMax = 100_000
    /// 小数 1 つの数字の個数の上限
    public static let digTotal = 15
    /// 小数点以下の桁数の上限
    public static let digFrac = 9
    /// 共通の桁数にそろえた値の絶対値の上限（これ未満）
    public static let scaledMax = 1_000_000_000_000_000

    /// 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE
    public static func ck(_ x: Big) throws -> Int { try checkBig(x) }

    /// 小数の文字列 → (整数, 小数点以下の桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE
    public static func parseDec(_ s: String) throws -> (Int, Int) {
        guard let (neg, ip, fp) = splitDecimal(s) else { throw BizError.invalid("小数ではありません", errorCode: BizcoreErrorCodes.notDecimal) }
        if ip.count + fp.count > digTotal || fp.count > digFrac { throw BizError.range("小数の桁が多すぎます", errorCode: BizcoreErrorCodes.decimalTooLong) }
        var v = 0
        for c in ip { v = v * 10 + Int(c - 0x30) }
        for c in fp { v = v * 10 + Int(c - 0x30) }
        return (neg ? -v : v, fp.count)
    }

    /// spec の小数 → (整数, 桁数)。形・桁数の誤りは !INVALID@名前
    public static func sDec(_ sp: Spec, _ name: String) throws -> (Int, Int) {
        guard let v = sp.get(name) else { throw BizError.invalid(at: name, "spec に必要な名前がありません", errorCode: BizcoreErrorCodes.specMissingName) }
        do { return try parseDec(v) } catch { throw BizError.invalid(at: name, "小数の指定が不正です", errorCode: BizcoreErrorCodes.badDecimalSpec) }
    }

    /// 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE
    public static func rescale(_ m: Int, _ sc: Int, _ S: Int) throws -> Int {
        var x = m
        var k = S - sc
        while k > 0 {
            let (y, o) = x.multipliedReportingOverflow(by: 10)
            if o { throw BizError.range("値が大きすぎます", errorCode: BizcoreErrorCodes.valueTooLarge) }
            x = y
            k -= 1
        }
        if (x < 0 ? -x : x) >= scaledMax { throw BizError.range("値が大きすぎます", errorCode: BizcoreErrorCodes.valueTooLarge) }
        return x
    }

    /// 小数の文字列の一覧 → (共通の桁数にそろえた整数のリスト, S)。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE
    public static func parseDlist(_ items: [String], nmax: Int = nMax) throws -> ([Int], Int) {
        if items.isEmpty { return ([], 0) }
        var ps: [(Int, Int)] = []
        ps.reserveCapacity(items.count)
        for p in items { ps.append(try parseDec(p)) }
        if ps.count > nmax { throw BizError.range("件数が多すぎます", errorCode: BizcoreErrorCodes.tooManyItems) }
        var S = 0
        for (_, sc) in ps where sc > S { S = sc }
        return (try ps.map { try rescale($0.0, $0.1, S) }, S)
    }

    /// 桁数 S の整数のリストを桁数 S2（>= S）にそろえる
    public static func realign(_ xs: [Int], _ S: Int, _ S2: Int) throws -> [Int] {
        try xs.map { try rescale($0, S, S2) }
    }

    /// 文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）
    @discardableResult
    public static func needList<T>(_ items: [T], nmax: Int = nMax) throws -> [T] {
        if items.count > nmax { throw BizError.range("件数が多すぎます", errorCode: BizcoreErrorCodes.tooManyItems) }
        return items
    }

    /// 表の行数を確かめる（nmax を超えたら !RANGE）
    @discardableResult
    public static func needRows(_ rows: [[String]], nmax: Int = nMax) throws -> [[String]] {
        if rows.count > nmax { throw BizError.range("行が多すぎます", errorCode: BizcoreErrorCodes.tooManyRows) }
        return rows
    }

    /// (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）
    public static func fmtDec(_ m: Int, _ sc: Int) -> String { fmtDec(Big(m), sc) }

    public static func fmtDec(_ m: Big, _ sc: Int) -> String {
        var body = m.abs.description
        if sc > 0 {
            if body.utf8.count < sc + 1 { body = String(repeating: "0", count: sc + 1 - body.utf8.count) + body }
            var u = Array(body.utf8)
            u.insert(0x2E, at: u.count - sc)
            body = String(decoding: u, as: UTF8.self)
        }
        return (m.isNeg && !m.isZero) ? "-" + body : body
    }

    /// 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE
    public static func fmtAns(_ m: Big, _ sc: Int) throws -> String { fmtDec(Big(try ck(m)), sc) }
    public static func fmtAns(_ m: Int, _ sc: Int) throws -> String { fmtDec(m, sc) }

    /// 端数処理の番号 0〜3（外は !INVALID）
    public static func pMode(_ mode: Int) throws -> Int { try checkRoundMode(mode) }

    /// 小数点以下の桁数 0〜9（外は !INVALID）
    public static func pDigits(_ d: Int) throws -> Int {
        if d < 0 || d > digFrac { throw BizError.invalid("桁数が 0〜9 ではありません", errorCode: BizcoreErrorCodes.badDigits) }
        return d
    }

    /// num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし。上限と比べるだけの値に使う）
    public static func divRoundNock(_ num: Big, _ den: Big, _ e: Int, _ mode: Int) throws -> Big {
        if e >= 0 { return try bigRoundDiv(num * Big.pow10(e), den, mode) }
        return try bigRoundDiv(num, den * Big.pow10(-e), mode)
    }

    /// num ÷ den × 10^e を端数処理した整数。途中は 64 ビットを超えてよい。答えが 64 ビットに入らなければ !RANGE
    public static func divRound(_ num: Big, _ den: Big, _ e: Int, _ mode: Int) throws -> Int {
        try ck(try divRoundNock(num, den, e, mode))
    }

    /// 値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する
    public static func scaledDiv(_ num: Big, _ den: Big, _ sFrom: Int, _ d: Int, _ mode: Int) throws -> Int {
        try divRound(num, den, d - sFrom, mode)
    }

    /// sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。整数の平方根で正確に
    public static func sqrtRatioRound(_ W: Big, _ D: Big, _ e: Int, _ mode: Int) throws -> Int {
        let X = W * Big.pow10(2 * e)
        let r = try isqrt(X.quoRem(D).0)
        if mode == 0 { return try ck(r) }
        let exact = (r * r * D == X)
        if mode == 2 { return try ck(r + (exact ? 0 : 1)) }
        let lhs = X * 4
        let two = r * 2 + 1
        let rhs = D * (two * two)
        let up: Bool
        if mode == 1 {
            up = lhs >= rhs
        } else {
            up = lhs > rhs || (lhs == rhs && r.isOdd)
        }
        return try ck(r + (up ? 1 : 0))
    }
}

extension Bz {
    /// 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID
    public static func colDec(_ rows: [[String]], _ c: Int, rowTooShort: String? = nil) throws -> ([Int], Int) {
        var ps: [(Int, Int)] = []
        for r in rows {
            if r.count <= c { throw BizError.invalid("行の列が足りません", errorCode: rowTooShort) }
            ps.append(try Bz.parseDec(r[c]))
        }
        if ps.isEmpty { return ([], 0) }
        var S = 0
        for (_, sc) in ps where sc > S { S = sc }
        return (try ps.map { try Bz.rescale($0.0, $0.1, S) }, S)
    }
}
