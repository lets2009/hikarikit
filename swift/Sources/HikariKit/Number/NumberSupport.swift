// 番号モジュールの共通部品（内部用）

/// 番号モジュールのエラー（検査用数字を計算できない入力・整形できない番号 など）
public struct HikariKitNumberError: Error, CustomStringConvertible {
    public internal(set) var message: String
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ message: String, errorCode: String? = nil) {
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.errorCode = errorCode
    }

    public var description: String { message }
}

/// 半角数字だけで、len 桁（len < 0 なら 1 桁以上）か
func isAsciiDigits(_ s: String, _ len: Int) -> Bool {
    let u = s.utf8
    if u.isEmpty || (len >= 0 && u.count != len) { return false }
    for b in u where b < 0x30 || b > 0x39 { return false }
    return true
}

/// 半角数字の列を、各桁の値の配列にする（事前に isAsciiDigits で確かめておく）
func digitValues(_ s: String) -> [Int] {
    s.utf8.map { Int($0) - 0x30 }
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitNumberError: LookError {
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
