/// 名寄せモジュールのエラー。flags・corpMode が範囲外のときに投げる（正解表の `!INVALID`）。
public struct HikariKitNayoseError: Error, CustomStringConvertible {
    public internal(set) var message: String
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ message: String, errorCode: String? = nil) {
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.errorCode = errorCode
    }

    public var description: String { message }
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitNayoseError: LookError {
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
