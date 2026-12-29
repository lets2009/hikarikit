//! 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 金額が扱える範囲の外です
pub const AMOUNT_OUT_OF_RANGE: &str = "HK-MONEY-0001";

/// 税率が 0〜100 の外です
pub const RATE_OUT_OF_RANGE: &str = "HK-MONEY-0002";

/// 割る数が 0 以下です
pub const DENOMINATOR_NOT_POSITIVE: &str = "HK-MONEY-0003";

/// 漢数字・大字にできる範囲の外です
pub const KANJI_OUT_OF_RANGE: &str = "HK-MONEY-0004";

/// 領収書の金額が扱える範囲の外です
pub const RECEIPT_AMOUNT_OUT_OF_RANGE: &str = "HK-MONEY-0005";

/// 表の欄が整数ではありません
pub const CELL_NOT_INTEGER: &str = "HK-MONEY-0006";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_TAX_ROUND: &str = "numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_TAX_TAX_OF_NET: &str = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_TAX_GROSS_OF_NET: &str = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_TAX_TAX_IN_GROSS: &str = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_TAX_NET_OF_GROSS: &str = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_TAX_INVOICE: &str = "lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_NUMBERS_TO_KANJI: &str = "number|HK-MONEY-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_NUMBERS_TO_DAIJI: &str = "number|HK-MONEY-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT: &str = "number|HK-MONEY-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_NUMBERS_WITH_COMMAS: &str = "number|HK-COM-0005=0";
