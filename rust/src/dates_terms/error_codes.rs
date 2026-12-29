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

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_PARSE: &str = "text|HK-TERMS-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_FORMAT: &str = "text|HK-BIZ-0005=0 HK-BIZ-0018=0 HK-TERMS-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_CLOSING_DATE: &str = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_CLOSING_PERIOD: &str = "date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_CLOSING_DATES: &str = "from_ym,to_ym,closing_day=|HK-CALC-0002=0.1 HK-TERMS-0003=2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_FISCAL_MONTH: &str = "date,closing_day=,naming=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_FISCAL_MONTH_RANGE: &str = "ym,closing_day=,naming=|HK-CALC-0002=0 HK-COM-0001=2 HK-TERMS-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_PAYMENT_DATE: &str = "date,terms,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_PAYMENT_DATES: &str = "from_ym,to_ym,terms,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CALC-0002=0.1 HK-COM-0001=4 HK-TERMS-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_BILL_DUE_DATE: &str = "date,site,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_PRORATE: &str = "amount,from,to,basis=,mode=|HK-CALC-0007=1.2 HK-COM-0001=3.4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_PRORATE_BUSINESS: &str = "amount,from,to,calendar,mode=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0007=1.2 HK-COM-0001=4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_CONTRACT_END: &str = "start,term,first_day=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_WARRANTY_END: &str = "delivery,term|HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_RENEWAL_END: &str = "start,term,n=,first_day=|HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1 HK-TERMS-0008=2 HK-TERMS-0009=2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_CURRENT_TERM: &str = "start,term,on,first_day=|HK-COM-0001=3 HK-COM-0002=0.2 HK-DATE-0002=2 HK-TERMS-0001=1 HK-TERMS-0009=0.2 HK-TERMS-0010=0.2";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_NOTICE_DEADLINE: &str = "base,notice,end_mode=,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-COM-0001=2.4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_TERMS_RECUR_NEXT: &str = "rule,anchor,from,n=,calendar|HK-BIZ-0005=0 HK-BIZ-0014=3 HK-BIZ-0017=0 HK-BIZ-0018=0 HK-CAL-0001=4 HK-CAL-0003=4 HK-COM-0002=1.2 HK-DATE-0001=1.2 HK-DATE-0002=1.2 HK-TERMS-0008=3 HK-TERMS-0015=0";
