// 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 名寄せのエラー番号
public enum NayoseErrorCodes {
    /// flags が 0〜255 の外です
    public static let badFlags = "HK-NAYOSE-0001"
}
