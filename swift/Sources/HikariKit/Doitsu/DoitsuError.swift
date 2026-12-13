/// 同一判定モジュールのエラー。spec・列・比べる組の数が不正のときに投げる（正解表の `!INVALID`）。
public struct HikariKitDoitsuError: Error, CustomStringConvertible {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var description: String { message }
}
