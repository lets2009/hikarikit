//! 日付モジュール: 和暦（元号）・祝日・営業日・締め日／支払日・年齢。
//!
//! 日付は年月日だけを持つ [`Date`] で表し、時刻やタイムゾーンには左右されない。
//! 失敗は [`DateError`]（種類は [`DateErrorKind`]）で返す。

pub mod error_codes;
mod adjust;
mod ages;
mod business;
mod date;
mod era;
mod error;
mod holidays;
mod wareki;

pub use adjust::Adjust;
pub use ages::{age, school_entry_year};
pub use business::{
    BusinessCalendar, OFF_BANK, OFF_HOLIDAY, OFF_SAT, OFF_SUN, OFF_YEAREND,
};
pub use date::{Date, Weekday};
pub use era::Era;
pub use error::{DateError, DateErrorKind};
pub use holidays::{is_holiday, name_of, MAX_YEAR, MIN_YEAR};
pub use wareki::{era_of, era_year, format, format_style, parse, to_date, Style, MIN_DATE};
