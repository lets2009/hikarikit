//! 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 表の行の列が足りません
pub const ROW_TOO_SHORT: &str = "HK-AGG-0001";

/// 月度の名前の付け方と締め日が合いません
pub const BAD_NAMING_CLOSING: &str = "HK-AGG-0002";

/// 年齢階級の幅が 1〜100 の外です
pub const BAD_BAND_WIDTH: &str = "HK-AGG-0003";

/// 「何歳以上」とまとめる年齢が正しくありません
pub const BAD_OPEN_FROM: &str = "HK-AGG-0004";

/// 年齢が負です
pub const AGE_NEGATIVE: &str = "HK-AGG-0005";

/// 基準日より後の生年月日があります
pub const BIRTH_AFTER_BASE_DATE: &str = "HK-AGG-0006";

/// 階級の幅が 0 以下です
pub const BAD_CLASS_WIDTH: &str = "HK-AGG-0007";

/// 集計方法が sum か count ではありません
pub const BAD_AGG: &str = "HK-AGG-0008";

/// 並び順が first か asc ではありません
pub const BAD_ORDER: &str = "HK-AGG-0009";

/// 期間が長すぎます
pub const PERIOD_TOO_LONG: &str = "HK-AGG-0010";

/// 年齢が 200 を超えています
pub const AGE_TOO_LARGE: &str = "HK-AGG-0011";

/// 階級の数が多すぎます
pub const TOO_MANY_CLASSES: &str = "HK-AGG-0012";
