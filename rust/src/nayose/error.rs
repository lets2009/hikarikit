use std::fmt;

/// 名寄せモジュールのエラー（flags が 0〜255 の外、corp_mode が 0〜2 の外）。
/// 正解表の `!INVALID` に当たる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NayoseError {
    message: String,
}

impl NayoseError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        NayoseError {
            message: message.into(),
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }
}

impl fmt::Display for NayoseError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for NayoseError {}
