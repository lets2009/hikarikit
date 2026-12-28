// spec（名前=値;名前=値）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む（docs/porting-guide-4.md §3）。
//   - 空の文字列は空の指定。要素は ; で区切る。空の要素（;;・末尾の ;）は読み飛ばす。空白は取り除かない。
//   - = の無い要素・名前が空の要素は !INVALID@spec。知らない名前・同じ名前が 2 回は !INVALID@名前。
//   - 値の誤り・必須の名前が無いときは !INVALID@名前。数は ASCII の数字だけ。

/// 読み取った spec（名前の並びは書いた順）
public struct Spec {
    public private(set) var items: [(name: String, value: String)] = []

    public func has(_ name: String) -> Bool { items.contains { $0.name == name } }
    public func get(_ name: String) -> String? { items.first { $0.name == name }?.value }
    public var names: [String] { items.map { $0.name } }

    fileprivate mutating func put(_ n: String, _ v: String) { items.append((n, v)) }
}

extension Bz {
    /// spec を読む。allowed 以外の名前・重複・必須の名前が無いのは !INVALID@名前
    public static func parseSpec(_ text: String, allowed: [String], required: [String] = [], location: String = "spec") throws -> Spec {
        var out = Spec()
        if !text.isEmpty {
            // ; も = もコードポイント 1 つ（ASCII）。バイト列で分けてよい
            for part0 in Array(text.utf8).split(separator: 0x3B, omittingEmptySubsequences: false) {
                let part = Array(part0)
                if part.isEmpty { continue }
                guard let i = part.firstIndex(of: 0x3D), i > 0 else {
                    throw BizError.invalid(at: location, "spec の書き方が不正です", errorCode: BizcoreErrorCodes.specSyntax)
                }
                let name = String(decoding: part[0..<i], as: UTF8.self)
                let value = String(decoding: part[(i + 1)...], as: UTF8.self)
                if !allowed.contains(where: { $0.utf8.elementsEqual(name.utf8) }) {
                    throw BizError.invalid(at: name, "spec の名前が不正です", errorCode: BizcoreErrorCodes.specUnknownName)
                }
                if out.items.contains(where: { $0.name.utf8.elementsEqual(name.utf8) }) {
                    throw BizError.invalid(at: name, "spec の名前が不正です", errorCode: BizcoreErrorCodes.specUnknownName)
                }
                out.put(name, value)
            }
        }
        for name in required where !out.has(name) {
            throw BizError.invalid(at: name, "spec に必要な名前がありません", errorCode: BizcoreErrorCodes.specMissingName)
        }
        return out
    }

    /// spec の整数。無ければ default（default が nil なら !INVALID@名前）
    public static func specInt(_ s: Spec, _ name: String, lo: Int? = nil, hi: Int? = nil, default def: Int? = nil,
                               rangeIsError: Bool = false) throws -> Int {
        guard let v = s.get(name) else {
            guard let d = def else { throw BizError.invalid(at: name, "spec に必要な名前がありません", errorCode: BizcoreErrorCodes.specMissingName) }
            return d
        }
        return try parseAsciiInt(v, lo: lo, hi: hi, location: name, rangeIsError: rangeIsError)
    }

}
