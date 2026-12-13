//! 拡充の新しいモジュールのエラー。種類は RANGE・INVALID・PARSE（と表の形の PROTOCOL）。場所（where）を持てる。

use std::fmt;

/// エラーの種類
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    /// 扱える範囲の外（金額・件数・日付など）
    Range,
    /// 値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）
    Invalid,
    /// 文字列を読み取れない（時刻・数の書き方など）
    Parse,
    /// 表の引数の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）
    Protocol,
}

impl Kind {
    /// 実行役の書き方の名前（`RANGE`・`INVALID`・`PARSE`・`PROTOCOL`）
    pub fn name(self) -> &'static str {
        match self {
            Kind::Range => "RANGE",
            Kind::Invalid => "INVALID",
            Kind::Parse => "PARSE",
            Kind::Protocol => "PROTOCOL",
        }
    }
}

/// 拡充の新しいモジュールのエラー。`location` が場所（`None` なら無し。空の文字列と区別する）。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Error {
    kind: Kind,
    message: String,
    location: Option<String>,
}

/// 結果の型
pub type Res<T> = Result<T, Error>;

impl Error {
    /// 種類
    pub fn kind(&self) -> Kind {
        self.kind
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }

    /// 場所（無ければ None）
    pub fn location(&self) -> Option<&str> {
        self.location.as_deref()
    }

    /// 実行役の書き方（`!RANGE`・`!INVALID@spec` など）
    pub fn code(&self) -> String {
        match &self.location {
            Some(w) => format!("!{}@{}", self.kind.name(), w),
            None => format!("!{}", self.kind.name()),
        }
    }
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.kind.name(), self.message)
    }
}

/// 標準のエラー（日付の部品の `DateError`・`MoneyError` など）を `?` で受ける。bizcore は日付のモジュールに依存しないので、
/// 種類は表示の頭（`RANGE: …`・`INVALID: …`・`PARSE: …`。日付のエラーの書き方）から戻し、無ければ INVALID にする。場所は付かない。
/// 場所つきのエラー（会社のカレンダー）は使う側が `Error::from_kind_name(種類, 説明, 場所)` で変換する。
/// （`Error` 自身は `std::error::Error` にしない。そうしないと、この `From` が `From<T> for T` とぶつかる）
impl<E: std::error::Error> From<E> for Error {
    fn from(e: E) -> Error {
        let s = e.to_string();
        match s.split_once(": ") {
            Some((k, m)) if matches!(k, "RANGE" | "INVALID" | "PARSE") => Error::from_kind_name(k, m, None),
            _ => Error::new(Kind::Invalid, &s, None),
        }
    }
}

impl Error {
    /// 種類・説明文・場所から作る（日付の部品のエラーを種類を変えずに通すときなどに使う。
    /// bizcore は日付のモジュールに依存しないので、`DateError` からの変換は使う側のモジュールが書く）
    pub fn new(kind: Kind, message: &str, location: Option<&str>) -> Error {
        Error {
            kind,
            message: message.to_string(),
            location: location.map(String::from),
        }
    }

    /// 種類の名前（`RANGE`・`INVALID`・`PARSE`）・説明文・場所から作る。知らない名前は INVALID
    pub fn from_kind_name(kind: &str, message: &str, location: Option<&str>) -> Error {
        let k = match kind {
            "RANGE" => Kind::Range,
            "PARSE" => Kind::Parse,
            "PROTOCOL" => Kind::Protocol,
            _ => Kind::Invalid,
        };
        Error::new(k, message, location)
    }
}

/// 範囲の外（場所は付けない）
pub fn range_msg(msg: &str) -> Error {
    Error {
        kind: Kind::Range,
        message: msg.to_string(),
        location: None,
    }
}

/// 既定の文の範囲の外
pub fn range() -> Error {
    range_msg("範囲の外です")
}

/// 場所なしの INVALID
pub fn invalid(msg: &str) -> Error {
    Error {
        kind: Kind::Invalid,
        message: msg.to_string(),
        location: None,
    }
}

/// 場所つき（`None` なら場所なし）の INVALID
pub fn invalid_at(location: Option<&str>, msg: &str) -> Error {
    let mut message = msg.to_string();
    if let Some(w) = location {
        if !w.is_empty() {
            message.push_str(&format!("（{}）", w));
        }
    }
    Error {
        kind: Kind::Invalid,
        message,
        location: location.map(String::from),
    }
}

/// 場所つきの INVALID
pub fn invalid_w(location: &str, msg: &str) -> Error {
    invalid_at(Some(location), msg)
}

/// 読み取れない（PARSE。場所は付けない）
pub fn parse_err(msg: &str) -> Error {
    Error {
        kind: Kind::Parse,
        message: msg.to_string(),
        location: None,
    }
}

/// 表の列の数の誤り（PROTOCOL）
pub fn shape_err(msg: &str) -> Error {
    Error {
        kind: Kind::Protocol,
        message: msg.to_string(),
        location: None,
    }
}
