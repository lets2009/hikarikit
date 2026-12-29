// 金額モジュールの共通部品

/// 金額モジュールのエラー（範囲外の金額・不正な税率や端数処理の指定）。正解表の `!INVALID` に対応
public struct HikariKitMoneyError: Error, CustomStringConvertible {
    public internal(set) var message: String
    /// エラー番号（`HK-…`。一覧は docs/error-codes.md。番号なしで作ったときは nil）。文面の先頭にも `[番号] ` が付く
    public let errorCode: String?

    public init(_ message: String, errorCode: String? = nil) {
        self.message = errorCode.map { "[\($0)] " + message } ?? message
        self.errorCode = errorCode
    }

    public var description: String { message }
}

/// 端数処理の方法。番号（code）は Java 版・C 版・COBOL 版などと同じ
public enum Rounding: Int, CaseIterable {
    /// 切り捨て（0 に近いほうへ。-1.5 → -1）
    case down = 0
    /// 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    case halfUp = 1
    /// 切り上げ（0 から遠いほうへ。-1.2 → -2）
    case up = 2
    /// 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
    case halfEven = 3

    /// 番号
    public var code: Int { rawValue }

    /// 番号から。範囲外なら `HikariKitMoneyError`
    public init(code: Int) throws {
        guard let r = Rounding(rawValue: code) else {
            throw HikariKitMoneyError("端数処理の番号が不正です: \(code)", errorCode: ComErrorCodes.badEnum)
        }
        self = r
    }
}

// エラーの文に「見る引数」を足す（ComErrorDetail.swift）
extension HikariKitMoneyError: LookError {
    var lookText: String { message }
    func lookRewritten(_ text: String) -> Error {
        var c = self
        c.message = text
        return c
    }
}
