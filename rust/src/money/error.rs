use std::fmt;

/// 金額モジュールのエラー（範囲外の金額・不正な税率や端数処理の指定）
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MoneyError {
    message: String,
}

impl MoneyError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        MoneyError {
            message: message.into(),
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }
}

impl fmt::Display for MoneyError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for MoneyError {}
