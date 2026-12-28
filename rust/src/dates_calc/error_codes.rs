//! 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付が YYYY-MM-DD の形ではありません
pub const DATE_FORMAT: &str = "HK-CALC-0001";

/// 年月が YYYY-MM の形ではありません
pub const YEAR_MONTH_FORMAT: &str = "HK-CALC-0002";

/// 月が 1〜12 の外です
pub const BAD_MONTH: &str = "HK-CALC-0003";

/// 年度の始まりの月が 1〜12 の外です
pub const BAD_FISCAL_START_MONTH: &str = "HK-CALC-0004";

/// 何番目か、曜日の指定が不正です
pub const BAD_NTH_OR_WEEKDAY: &str = "HK-CALC-0005";

/// その月に該当の曜日がありません
pub const NO_SUCH_WEEKDAY_IN_MONTH: &str = "HK-CALC-0006";

/// 終了日が開始日より前です
pub const END_BEFORE_START: &str = "HK-CALC-0007";

/// 期間の始めが終わりより後です
pub const PERIOD_REVERSED: &str = "HK-CALC-0008";

/// 一覧が 3,700 個を超えます
pub const LIST_TOO_LONG: &str = "HK-CALC-0009";

/// 曜日の組み合わせが 1〜127 の外です
pub const BAD_WEEKDAY_MASK: &str = "HK-CALC-0010";

/// 元号の名前か年が不正です
pub const BAD_ERA_NAME_OR_YEAR: &str = "HK-CALC-0011";

/// その元号にない年です
pub const NO_SUCH_ERA_YEAR: &str = "HK-CALC-0012";

/// 決まった桁数の半角数字ではありません
pub const CODE_DIGITS: &str = "HK-CALC-0013";

/// 元号の番号か年が不正です
pub const BAD_ERA_NUMBER_OR_YEAR: &str = "HK-CALC-0014";
