use crate::dates_calc::{DateError, DateErrorKind};
use std::fmt;

/// 会社のカレンダーのエラー。日付モジュールと同じ種類（[`DateErrorKind`]）に、定義の誤りの場所を持つ。
///
/// 場所（`yearly:2`・`weekly`・`foo` など）が無ければ `None`、名前が空のときは `Some("")`
/// （実行役の取り決めでは `!INVALID@yearly:2`・`!INVALID@`・場所が無ければ `!INVALID`）。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CalendarError {
    kind: DateErrorKind,
    message: String,
    location: Option<String>,
}

impl CalendarError {
    /// 原因の種類
    pub fn kind(&self) -> DateErrorKind {
        self.kind
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }

    /// 誤りの場所（名前か `名前:何番目`）。無ければ None
    pub fn location(&self) -> Option<&str> {
        self.location.as_deref()
    }

    /// 定義の誤り（INVALID）。場所つき
    pub(crate) fn invalid_at(location: Option<&str>) -> CalendarError {
        let mut message = String::from("カレンダーの定義が不正です");
        if let Some(w) = location {
            if !w.is_empty() {
                message.push_str(&format!("（{}）", w));
            }
        }
        CalendarError {
            kind: DateErrorKind::Invalid,
            message,
            location: location.map(String::from),
        }
    }
}

impl From<DateError> for CalendarError {
    fn from(e: DateError) -> CalendarError {
        CalendarError {
            kind: e.kind(),
            message: e.message().to_string(),
            location: None,
        }
    }
}

impl fmt::Display for CalendarError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.kind.name(), self.message)
    }
}

impl std::error::Error for CalendarError {}
