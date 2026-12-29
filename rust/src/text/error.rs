use std::fmt;

/// 文字モジュールのエラー。変換できなかった文字の位置が分かる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TextError {
    index: usize,
    message: String,
    code: Option<&'static str>,
}

impl TextError {
    /// エラーを作る
    pub fn new(index: usize, message: impl Into<String>) -> Self {
        TextError {
            index,
            message: message.into(),
            code: None,
        }
    }

    /// 変換できなかった文字の位置（コードポイント単位・0 始まり）
    pub fn index(&self) -> usize {
        self.index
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
}

crate::com_error_detail::impl_look!(TextError);

impl fmt::Display for TextError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for TextError {}
