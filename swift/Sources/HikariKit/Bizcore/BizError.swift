// 拡充の新しいモジュールのエラー。種類は RANGE・INVALID・PARSE（と表の形の PROTOCOL）。場所（location）を持てる。
// 場所を付けるのは INVALID だけ（docs/boundary-rules.md §1.2）。場所が無い（nil）ことと空の文字列は区別する。

/// 拡充の新しいモジュールのエラー
public struct BizError: Error, CustomStringConvertible {
    /// エラーの種類。値は実行役の書き方（`!` の後ろ）
    public enum Kind: String {
        /// 扱える範囲の外（金額・件数・日付など）
        case range = "RANGE"
        /// 値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）
        case invalid = "INVALID"
        /// 文字列を読み取れない（時刻・数の書き方など）
        case parse = "PARSE"
        /// 表（table）の引数の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）
        case shape = "PROTOCOL"
    }

    public let kind: Kind
    public internal(set) var message: String
    /// 場所（無ければ nil）
    public let location: String?
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ kind: Kind, _ message: String, location: String? = nil, errorCode: String? = nil) {
        self.kind = kind
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.location = location
        self.errorCode = errorCode
    }

    /// 実行役の書き方（`!RANGE`・`!INVALID@spec` など）
    public var code: String { "!" + kind.rawValue + (location.map { "@" + $0 } ?? "") }

    public var description: String { "\(kind.rawValue): \(message)" }

    /// 範囲の外（場所は付けない）
    public static func range(_ message: String = "範囲の外です", errorCode: String? = nil) -> BizError { BizError(.range, message, errorCode: errorCode) }

    /// 場所なしの INVALID
    public static func invalid(_ message: String = "不正な値です", errorCode: String? = nil) -> BizError { BizError(.invalid, message, errorCode: errorCode) }

    /// 場所つき（nil なら場所なし）の INVALID
    public static func invalid(at location: String?, _ message: String = "不正な値です", errorCode: String? = nil) -> BizError {
        var m = message
        if let w = location, !w.isEmpty { m += "（\(w)）" }
        return BizError(.invalid, m, location: location, errorCode: errorCode)
    }

    /// 読み取れない（場所は付けない）
    public static func parse(_ message: String = "読み取れません", errorCode: String? = nil) -> BizError { BizError(.parse, message, errorCode: errorCode) }

    /// 表の列の数の誤り
    public static func shape(_ message: String = "表の列の数が違います", errorCode: String? = nil) -> BizError { BizError(.shape, message, errorCode: errorCode) }
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension BizError: LookError {
    var lookWhere: String? { location }
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
