/// 突合モジュールのエラー。spec・列・金額が不正のときに投げる（正解表の `!INVALID`）。
public struct HikariKitTsugoError: Error, CustomStringConvertible {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var description: String { message }
}
