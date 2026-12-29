use std::fmt;

/// 原因の種類（C 版のエラー番号と対応）
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum DateErrorKind {
    /// 対応範囲の外（C 版 UF_ERR_RANGE）
    Range,
    /// 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID）
    Invalid,
    /// 文字列を読み取れない（C 版 UF_ERR_PARSE）
    Parse,
}

impl DateErrorKind {
    /// 正解表での名前（`RANGE`・`INVALID`・`PARSE`）
    pub fn name(self) -> &'static str {
        match self {
            DateErrorKind::Range => "RANGE",
            DateErrorKind::Invalid => "INVALID",
            DateErrorKind::Parse => "PARSE",
        }
    }
}

/// 日付モジュールのエラー。[`DateError::kind`] で原因の種類が分かる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DateError {
    kind: DateErrorKind,
    message: String,
    code: Option<&'static str>,
}

impl DateError {
    /// エラーを作る
    pub fn new(kind: DateErrorKind, message: impl Into<String>) -> Self {
        DateError {
            kind,
            message: message.into(),
            code: None,
        }
    }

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

    pub(crate) fn range(message: impl Into<String>) -> Self {
        Self::new(DateErrorKind::Range, message)
    }

    pub(crate) fn invalid(message: impl Into<String>) -> Self {
        Self::new(DateErrorKind::Invalid, message)
    }

    pub(crate) fn parse(message: impl Into<String>) -> Self {
        Self::new(DateErrorKind::Parse, message)
    }
}

crate::com_error_detail::impl_look!(DateError);

impl fmt::Display for DateError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.kind.name(), self.message)
    }
}

impl std::error::Error for DateError {}
