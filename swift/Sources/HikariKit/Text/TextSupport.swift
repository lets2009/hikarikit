// 文字モジュールの共通部品（内部用）。文字は Unicode スカラー（コードポイント）単位で扱う。

/// 文字モジュールのエラー。`index` は変換できなかった文字の位置（コードポイント単位・0 始まり）。
public struct HikariKitTextError: Error, CustomStringConvertible {
    public let index: Int
    public internal(set) var message: String
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(index: Int, message: String, errorCode: String? = nil) {
        self.index = index
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.errorCode = errorCode
    }

    public var description: String { message }
}

/// 文字列 → コードポイントの配列
func codePoints(_ s: String) -> [UInt32] {
    s.unicodeScalars.map { $0.value }
}

/// コードポイントの配列 → 文字列（不正な値は無視）
func string(fromCodePoints cps: [UInt32]) -> String {
    var v = String.UnicodeScalarView()
    for c in cps {
        if let u = Unicode.Scalar(c) { v.append(u) }
    }
    return String(v)
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitTextError: LookError {
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
