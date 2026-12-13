use std::fmt;

/// 番号モジュールのエラー（検査用数字を計算できない入力・整形できない番号 など）
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NumberError {
    message: String,
}

impl NumberError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        NumberError {
            message: message.into(),
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }
}

impl fmt::Display for NumberError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for NumberError {}
