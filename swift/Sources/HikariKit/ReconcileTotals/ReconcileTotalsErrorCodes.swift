// 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 移行の照合のエラー番号
public enum ReconcileTotalsErrorCodes {
    /// 空のセルがあります
    public static let blankNumber = "HK-RECON-0001"

    /// コントロールトータルの指定が不正です
    public static let badControlSpec = "HK-RECON-0002"

    /// 行の列数が多すぎます
    public static let rowTooWide = "HK-RECON-0003"

    /// コントロールトータルの列が数字ではありません
    public static let badTotalColumn = "HK-RECON-0004"

    /// 区間の行数が 1 未満です
    public static let badBlockSize = "HK-RECON-0005"

    /// 区間の行数が多すぎます
    public static let blockSizeTooLarge = "HK-RECON-0006"
}
