// 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 帳票の組み立てのエラー番号
public enum ReportErrorCodes {
    /// 列番号の指定が不正です
    public static let badColumnList = "HK-REPORT-0001"

    /// 行の列数がそろっていません
    public static let raggedRows = "HK-REPORT-0002"

    /// 列がありません
    public static let noColumns = "HK-REPORT-0003"

    /// 列番号が列数を超えています
    public static let columnOutOfTable = "HK-REPORT-0004"

    /// キーが多すぎます
    public static let tooManyKeys = "HK-REPORT-0005"

    /// 見出しの列の指定が不正です
    public static let badLabelColumn = "HK-REPORT-0006"

    /// キーの列は合計できません
    public static let sumKeyOverlap = "HK-REPORT-0007"

    /// 合計の列は 1 つです
    public static let badSumCount = "HK-REPORT-0008"

    /// キーの数より大きい段の見出しです
    public static let badLevelLabel = "HK-REPORT-0009"

    /// 行の種類が不正です
    public static let badRowKind = "HK-REPORT-0010"

    /// 見出しの行数が多すぎます
    public static let headTooLarge = "HK-REPORT-0011"

    /// 1 ページの行数が 1 未満です
    public static let perPageTooSmall = "HK-REPORT-0012"

    /// 1 ページの行数が多すぎます
    public static let perPageTooLarge = "HK-REPORT-0013"

    /// 件数が違います
    public static let countMismatch = "HK-REPORT-0014"

    /// ページ番号の並びが不正です
    public static let badPageNumbers = "HK-REPORT-0015"

    /// 制御文字は幅を決められません
    public static let controlChar = "HK-REPORT-0016"

    /// 幅の指定が範囲の外です
    public static let badWidth = "HK-REPORT-0017"

    /// 幅に入りません
    public static let textTooWide = "HK-REPORT-0018"
}
