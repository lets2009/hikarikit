/// `Nayose.companyParts(_:)` の結果：法人格の種類（番号）・位置・本体。
public struct CompanyParts: Equatable {
    /// 位置：法人格が無い
    public static let positionNone = 0
    /// 位置：名前の前（株式会社サンプル）
    public static let positionFront = 1
    /// 位置：名前の後ろ（サンプル株式会社）
    public static let positionBack = 2

    /// 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし
    public let type: Int
    /// 0 なし、1 前、2 後
    public let position: Int
    /// 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）。
    /// 比較は `body.unicodeScalars` で行うこと（String の == は正規化の違いを同一視する）。
    public let body: String
}
