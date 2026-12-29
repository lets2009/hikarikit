use std::fmt;

/// 番号モジュールのエラー（検査用数字を計算できない入力・整形できない番号 など）
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NumberError {
    message: String,
    code: Option<&'static str>,
}

impl NumberError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        NumberError {
            message: message.into(),
            code: None,
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }

    /// エラー番号（`HK-…`。番号の無い作り方では None）。文面の先頭にも `[番号] ` が付く
    pub fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// 別のエラーの文面（番号つき）を引き継ぐときに、その番号を持たせる（文面は変えない）
    #[allow(dead_code)]
    pub(crate) fn inherit(mut self, code: Option<&'static str>) -> Self {
        self.code = code;
        self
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

crate::com_error_detail::impl_look!(NumberError);

impl fmt::Display for NumberError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for NumberError {}
