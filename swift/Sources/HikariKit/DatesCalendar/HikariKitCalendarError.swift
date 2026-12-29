/// 会社のカレンダーの定義などの誤り（種類は常に INVALID）。`location` に場所（`yearly:2` や `weekly` など）が入る（無ければ nil）。
///
/// 実行役の取り決めでは `!INVALID@yearly:2` と書く（場所が空文字でも `@` は付ける。nil と空文字は区別する）。
/// 範囲外（RANGE）など定義の誤りでないエラーは、日付モジュールのエラー型のまま投げる。
public struct HikariKitCalendarError: Error, CustomStringConvertible {
    /// 原因の種類（常に INVALID）
    public let kind: DatesErrorKind
    /// 説明（日本語）
    public internal(set) var message: String
    /// 誤りの場所（名前か 名前:何番目）。無ければ nil
    public let location: String?
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ message: String, location: String? = nil, errorCode: String? = nil) {
        self.kind = .invalid
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.location = location
        self.errorCode = errorCode
    }

    public var description: String {
        "\(kind.rawValue)\(location.map { "@" + $0 } ?? ""): \(message)"
    }

    static func invalidAt(_ location: String? = nil, errorCode: String? = nil) -> HikariKitCalendarError {
        let suffix = (location ?? "").isEmpty ? "" : "（\(location!)）"
        return HikariKitCalendarError("カレンダーの定義が不正です" + suffix, location: location, errorCode: errorCode)
    }
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitCalendarError: LookError {
    var lookWhere: String? { location }
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
