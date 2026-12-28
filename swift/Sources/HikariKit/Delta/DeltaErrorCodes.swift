// 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 差分の抽出のエラー番号
public enum DeltaErrorCodes {
    /// 比べる列がキーの列と重なっています
    public static let colsOverlapKey = "HK-DELTA-0001"

    /// 同じキーの行があります
    public static let duplicateKey = "HK-DELTA-0002"
}
