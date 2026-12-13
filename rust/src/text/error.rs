use std::fmt;

/// 文字モジュールのエラー。変換できなかった文字の位置が分かる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TextError {
    index: usize,
    message: String,
}

impl TextError {
    /// エラーを作る
    pub fn new(index: usize, message: impl Into<String>) -> Self {
        TextError {
            index,
            message: message.into(),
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
}

impl fmt::Display for TextError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for TextError {}
