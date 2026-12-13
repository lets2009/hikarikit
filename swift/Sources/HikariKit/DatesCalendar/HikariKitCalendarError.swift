/// 会社のカレンダーの定義などの誤り（種類は常に INVALID）。`location` に場所（`yearly:2` や `weekly` など）が入る（無ければ nil）。
///
/// 実行役の取り決めでは `!INVALID@yearly:2` と書く（場所が空文字でも `@` は付ける。nil と空文字は区別する）。
/// 範囲外（RANGE）など定義の誤りでないエラーは、日付モジュールのエラー型のまま投げる。
public struct HikariKitCalendarError: Error, CustomStringConvertible {
    /// 原因の種類（常に INVALID）
    public let kind: DatesErrorKind
    /// 説明（日本語）
    public let message: String
    /// 誤りの場所（名前か 名前:何番目）。無ければ nil
    public let location: String?

    public init(_ message: String, location: String? = nil) {
        self.kind = .invalid
        self.message = message
        self.location = location
    }

    public var description: String {
        "\(kind.rawValue)\(location.map { "@" + $0 } ?? ""): \(message)"
    }

    static func invalidAt(_ location: String? = nil) -> HikariKitCalendarError {
        let suffix = (location ?? "").isEmpty ? "" : "（\(location!)）"
        return HikariKitCalendarError("カレンダーの定義が不正です" + suffix, location: location)
    }
}
