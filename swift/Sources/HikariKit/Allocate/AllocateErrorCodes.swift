// 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 按分・単価のエラー番号
public enum AllocateErrorCodes {
    /// 数量の小数点以下が 3 桁を超えています
    public static let qtyTooManyDecimals = "HK-ALLOC-0001"

    /// 負の値は使えません
    public static let negativeValue = "HK-ALLOC-0002"

    /// 数量が 0 以下です
    public static let qtyNotPositive = "HK-ALLOC-0003"

    /// 金額が 0 以上の整数ではありません
    public static let amountNotNonnegInteger = "HK-ALLOC-0004"

    /// 表が空です
    public static let tableEmpty = "HK-ALLOC-0005"

    /// 受払の行の形が正しくありません
    public static let badLedgerRow = "HK-ALLOC-0006"

    /// 加重平均の件数・桁数が正しくありません
    public static let weightedArgsInvalid = "HK-ALLOC-0007"

    /// 数量の合計が 0 です
    public static let qtyTotalZero = "HK-ALLOC-0008"

    /// 平均単価の桁数が 0〜6 の外です
    public static let priceScaleOutOfRange = "HK-ALLOC-0009"

    /// 払出が在庫より多いです
    public static let issueMoreThanStock = "HK-ALLOC-0010"

    /// 払出数量が正しくありません
    public static let issueQtyInvalid = "HK-ALLOC-0011"

    /// 値引きの率が 100 を超えています
    public static let discountRateOver100 = "HK-ALLOC-0012"

    /// 値引きの額が正しくありません
    public static let discountAmountInvalid = "HK-ALLOC-0013"

    /// 利益率（または桁数）が正しくありません
    public static let marginInvalid = "HK-ALLOC-0014"

    /// 値入率（または桁数）が正しくありません
    public static let markupInvalid = "HK-ALLOC-0015"

    /// 重みが正しくありません
    public static let weightsInvalid = "HK-ALLOC-0016"

    /// 人数が 1 より小さいです
    public static let peopleLessThan1 = "HK-ALLOC-0017"

    /// 明細・値引きが正しくありません
    public static let linesDiscountInvalid = "HK-ALLOC-0018"

    /// 明細・税率が正しくありません
    public static let linesTaxInvalid = "HK-ALLOC-0019"

    /// 金額が扱える範囲の外です
    public static let amountOutOfRange = "HK-ALLOC-0020"

    /// 結果が扱える範囲の外です
    public static let resultOutOfRange = "HK-ALLOC-0021"

    /// 在庫の数量・金額が扱える範囲の外です
    public static let stockOutOfRange = "HK-ALLOC-0022"

    /// 合計が扱える範囲の外です
    public static let sumOutOfRange = "HK-ALLOC-0023"

    /// 調整した値が負になります
    public static let adjustedNegative = "HK-ALLOC-0024"

    /// 人数が多すぎます
    public static let peopleTooMany = "HK-ALLOC-0025"
}
