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
    code: Option<&'static str>,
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

    /// エラー番号（`HK-…`。番号の無い作り方では None）。文面の先頭にも `[番号] ` が付く
    pub fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// エラー番号を付ける（文面の先頭に `[番号] ` を足す）
    pub fn with_code(mut self, code: &'static str) -> Self {
        if self.code.is_none() {
            self.message = format!("[{}] {}", code, self.message);
        }
        self.code = Some(code);
        self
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
            code: None,
        }
    }
}

impl From<DateError> for CalendarError {
    fn from(e: DateError) -> CalendarError {
        CalendarError {
            kind: e.kind(),
            message: e.message().to_string(),
            location: None,
            code: e.error_code(),
        }
    }
}

crate::com_error_detail::impl_look!(CalendarError, location);

impl fmt::Display for CalendarError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.kind.name(), self.message)
    }
}

impl std::error::Error for CalendarError {}
