//! 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 時刻が HH:MM の形ではありません
pub const CLOCK_FORMAT: &str = "HK-TIME-0001";

/// 分・秒が 00〜59 の外です
pub const MINUTE_OVER_59: &str = "HK-TIME-0002";

/// 時が 00〜47 の外です
pub const CLOCK_HOUR_OUT_OF_RANGE: &str = "HK-TIME-0003";

/// 時刻・時間の書き方が読み取れません
pub const UNREADABLE: &str = "HK-TIME-0004";

/// 午前・午後の時が 0〜11 の外です
pub const BAD_AMPM_HOUR: &str = "HK-TIME-0005";

/// 24 時以上は午前・午後で表せません
pub const AMPM_NOT_ALLOWED: &str = "HK-TIME-0006";

/// 小数点以下の桁数が 0〜4 の外です
pub const BAD_DECIMAL_DIGITS: &str = "HK-TIME-0007";

/// 丸める単位が 1〜1440 分の外です
pub const BAD_ROUND_UNIT: &str = "HK-TIME-0008";

/// 分・結果が 00:00〜47:59 の外です
pub const CLOCK_RESULT_OUT_OF_RANGE: &str = "HK-TIME-0009";

/// 足す分の絶対値が大きすぎます
pub const ADD_MINUTES_TOO_LARGE: &str = "HK-TIME-0010";

/// 終了が開始より前です
pub const TIME_PERIOD_REVERSED: &str = "HK-TIME-0011";

/// 時間が 99999 時間 59 分の外です
pub const DURATION_OUT_OF_RANGE: &str = "HK-TIME-0012";

/// 小数の時間が分で割り切れません
pub const NOT_WHOLE_MINUTE: &str = "HK-TIME-0013";

/// 日時が YYYY-MM-DD HH:MM の形ではありません
pub const DATETIME_FORMAT: &str = "HK-TIME-0014";

/// 日時の時刻が不正です
pub const BAD_DATETIME_TIME: &str = "HK-TIME-0015";

/// 日時が範囲の外です
pub const DATETIME_OUT_OF_RANGE: &str = "HK-TIME-0016";
