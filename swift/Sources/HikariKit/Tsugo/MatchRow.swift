/// 突合の結果の 1 行。状態、左・右の件番号（1 始まり。無い側は 0）、違った比べる項目の番号（`,` でつないだもの。無ければ空）。
public struct MatchRow: Equatable {
    public static let match = "MATCH"
    public static let diff = "DIFF"
    public static let left = "LEFT"
    public static let right = "RIGHT"
    public static let bad = "BAD"

    public let status: String
    public let leftIndex: Int
    public let rightIndex: Int
    public let columns: String

    public init(status: String, leftIndex: Int, rightIndex: Int, columns: String) {
        self.status = status
        self.leftIndex = leftIndex
        self.rightIndex = rightIndex
        self.columns = columns
    }

    /// 結果の表の 1 行（状態・左の件番号・右の件番号・違った列）
    public var toList: [String] { [status, String(leftIndex), String(rightIndex), columns] }
}
