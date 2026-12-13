/// 名寄せモジュールのエラー。flags・corpMode が範囲外のときに投げる（正解表の `!INVALID`）。
public struct HikariKitNayoseError: Error, CustomStringConvertible {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var description: String { message }
}
