//! 会社のカレンダーモジュール: 文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／
//! 営業時間で期限を求める／祝日の一覧。
//!
//! 定義の誤りは場所つきの INVALID（[`CalendarError::location`]。実行役では `!INVALID@場所`）。
//! 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
//! 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
//! 日付は [`Date`]、日時は `YYYY-MM-DD HH:MM` の文字列。依存は `dates_calc` だけ。

pub mod error_codes;
mod calendar;
mod error;

pub use calendar::*;
// 拡充の新しいモジュール（dates_terms・kessai・tsuhan・yoyaku）が使う内部の部品（Python 版 company_calendar の parse_calendar・_is_bd・_step・parse_hours・_hm・_parse_dt）
#[allow(unused_imports)]
pub(crate) use calendar::{fmt_dt, hm, parse_calendar, parse_dt, parse_hours, Cal};
pub use error::CalendarError;
