//! 締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 締め・支払い・期間・サイトの書き方が読み取れません
pub const UNREADABLE: &str = "HK-TERMS-0001";

/// 一緒に使えない名前が書かれています
pub const SPEC_KEY_NOT_ALLOWED: &str = "HK-TERMS-0002";

/// 締め日・支払日の日が範囲の外です
pub const BAD_CLOSING_DAY: &str = "HK-TERMS-0003";

/// 期間・サイトの長さが不正です
pub const BAD_TERM_LENGTH: &str = "HK-TERMS-0004";

/// 期間・サイトが長すぎます
pub const TERM_TOO_LONG: &str = "HK-TERMS-0005";

/// 月度の名づけ方と締め日が合いません
pub const NAMING_CLOSING_DAY: &str = "HK-TERMS-0006";

/// 月の一覧が 1,200 か月を超えます
pub const TOO_MANY_MONTHS: &str = "HK-TERMS-0007";

/// 回数・個数が不正です
pub const BAD_COUNT: &str = "HK-TERMS-0008";

/// 更新の回数が 10,000 回を超えます
pub const TOO_MANY_RENEWALS: &str = "HK-TERMS-0009";

/// 調べる日が開始日より前です
pub const ON_BEFORE_START: &str = "HK-TERMS-0010";

/// 金額が負です
pub const NEGATIVE_AMOUNT: &str = "HK-TERMS-0011";

/// 金額が 10^12 を超えます
pub const AMOUNT_TOO_LARGE: &str = "HK-TERMS-0012";

/// 開始と終了が同じ月ではありません
pub const NOT_SAME_MONTH: &str = "HK-TERMS-0013";

/// その月に営業日がありません
pub const NO_BUSINESS_DAY_IN_MONTH: &str = "HK-TERMS-0014";

/// 繰り返しの規則の種類か値が不正です
pub const BAD_RULE: &str = "HK-TERMS-0015";

/// 探す範囲が広すぎます
pub const SEARCH_TOO_WIDE: &str = "HK-TERMS-0016";
