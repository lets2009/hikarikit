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
    code: Option<&'static str>,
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

    /// エラー番号（`HK-…`。番号の無い作り方では None）。文面の先頭にも `[番号] ` が付く。
    /// （`code()` は実行役の書き方の `!RANGE@場所` を返す別のもの）
    pub fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// 別のエラー `from` の番号を引き継ぐ（種類・場所・文面は自分のまま。包み直すときに使う）
    pub fn inherit(mut self, from: &Error) -> Error {
        if let (None, Some(c)) = (self.code, from.code) {
            self.message = format!("[{}] {}", c, self.message);
            self.code = Some(c);
        }
        self
    }

    /// 別の型のエラーの番号（あれば）を引き継ぐ
    pub fn inherit_code(self, code: Option<&'static str>) -> Error {
        match code {
            Some(c) => self.with_code(c),
            None => self,
        }
    }

    /// エラー番号を付ける（文面の先頭に `[番号] ` を足す）
    pub fn with_code(mut self, code: &'static str) -> Error {
        if self.code.is_none() {
            self.message = format!("[{}] {}", code, self.message);
        }
        self.code = Some(code);
        self
    }

    /// 実行役の書き方（`!RANGE`・`!INVALID@spec` など）
    pub fn code(&self) -> String {
        match &self.location {
            Some(w) => format!("!{}@{}", self.kind.name(), w),
            None => format!("!{}", self.kind.name()),
        }
    }
}

crate::com_error_detail::impl_look!(Error, location);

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
    ///
    /// 文面の先頭が `[HK-…-0000] ` なら、その番号を持つエラーにする（番号つきのエラーの文面を通すとき、番号を引き継ぐ）。
    pub fn new(kind: Kind, message: &str, location: Option<&str>) -> Error {
        Error {
            kind,
            message: message.to_string(),
            location: location.map(String::from),
            code: leading_code(message),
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
        code: leading_code(msg),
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
        code: leading_code(msg),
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
        code: leading_code(&message),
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
        code: leading_code(msg),
    }
}

/// 表の列の数の誤り（PROTOCOL）
pub fn shape_err(msg: &str) -> Error {
    Error {
        kind: Kind::Protocol,
        message: msg.to_string(),
        location: None,
        code: leading_code(msg),
    }
}

/// 文面の先頭の `[HK-記号-0000] ` から番号を読む。番号は高々数百種類なので、読んだものは `'static` の表に 1 度だけ入れて使い回す
fn leading_code(message: &str) -> Option<&'static str> {
    use std::sync::Mutex;
    static SEEN: Mutex<Vec<&'static str>> = Mutex::new(Vec::new());
    let rest = message.strip_prefix("[HK-")?;
    let end = rest.find("] ")?;
    let body = &rest[..end];
    let (mark, num) = body.rsplit_once('-')?;
    let ok = !mark.is_empty()
        && mark.bytes().all(|b| b.is_ascii_uppercase())
        && num.len() == 4
        && num.bytes().all(|b| b.is_ascii_digit());
    if !ok {
        return None;
    }
    let code = &message[1..end + 4];
    let mut seen = SEEN.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(c) = seen.iter().find(|c| **c == code) {
        return Some(c);
    }
    let leaked: &'static str = Box::leak(code.to_string().into_boxed_str());
    seen.push(leaked);
    Some(leaked)
}
