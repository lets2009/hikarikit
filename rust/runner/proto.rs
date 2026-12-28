//! 実行役の取り決め（docs/runner-protocol.md）: 値の読み書き・エラーの表記・関数の表の型。
//! 計算の本体（hikarikit クレート）には依存しない。どのモジュールを選んでも入る。
#![allow(dead_code)]

/// 引数・戻り値の値
#[derive(Debug, Clone)]
pub enum Val {
    Null,
    Int(i64),
    Str(String),
    Bool(bool),
    /// 年・月・日（形と暦は確認済み）
    Date(i32, u32, u32),
    Bytes(Vec<u8>),
    Table(Vec<Vec<String>>),
    List(Vec<Val>),
}

impl Val {
    pub fn int(&self) -> i64 {
        if let Val::Int(n) = self {
            *n
        } else {
            0
        }
    }

    /// `int` 型の引数を i32 で。範囲外は INVALID
    pub fn i32(&self) -> Result<i32, E> {
        i32::try_from(self.int()).map_err(|_| E::invalid("整数の範囲を超えています"))
    }

    /// flags（足し合わせる整数）。32 ビットの並びとして受ける（負の数は上位ビットが立つ。定義の無いビットは製品が無視する）
    pub fn flags(&self) -> u32 {
        self.int() as i32 as u32
    }

    pub fn u32(&self) -> Result<u32, E> {
        u32::try_from(self.int()).map_err(|_| E::invalid("整数の範囲を超えています"))
    }

    pub fn opt_int(&self) -> Option<i64> {
        if let Val::Int(n) = self {
            Some(*n)
        } else {
            None
        }
    }

    pub fn str(&self) -> &str {
        if let Val::Str(s) = self {
            s
        } else {
            ""
        }
    }

    pub fn bool(&self) -> bool {
        matches!(self, Val::Bool(true))
    }

    pub fn ymd(&self) -> (i32, u32, u32) {
        if let Val::Date(y, m, d) = self {
            (*y, *m, *d)
        } else {
            (0, 0, 0)
        }
    }

    pub fn bytes(&self) -> &[u8] {
        if let Val::Bytes(b) = self {
            b
        } else {
            &[]
        }
    }

    pub fn table(&self) -> &[Vec<String>] {
        if let Val::Table(t) = self {
            t
        } else {
            &[]
        }
    }

    pub fn list(&self) -> &[Val] {
        if let Val::List(l) = self {
            l
        } else {
            &[]
        }
    }
}

/// 1 行の処理で出るエラー
#[derive(Debug)]
pub enum E {
    /// 取り決めの違反（!PROTOCOL）
    Proto(String),
    /// 関数が返したエラー（エラーの書き方・メッセージ）
    Err(String, String),
}

impl E {
    pub fn proto(m: impl Into<String>) -> E {
        E::Proto(m.into())
    }

    pub fn invalid(m: impl Into<String>) -> E {
        E::Err("!INVALID".to_string(), m.into())
    }

    /// 番号つきの INVALID（文面の先頭に `[番号] ` を付ける。実行役が自分で作る誤り）
    pub fn invalid_code(code: &str, m: impl Into<String>) -> E {
        E::Err("!INVALID".to_string(), format!("[{}] {}", code, m.into()))
    }

    pub fn code(c: impl Into<String>, m: impl Into<String>) -> E {
        E::Err(c.into(), m.into())
    }
}

/// 関数の呼び出し（引数は表の型どおりに読み済み。戻り値は書き方どおりの文字列）
pub type Func = fn(&[Val]) -> Result<String, E>;

/// 関数の表の 1 行。`types` は引数の型を空白で並べたもの（末尾 `?` は省略可）
pub struct Entry {
    pub id: &'static str,
    pub types: &'static str,
    pub f: Func,
}

pub const NULL: &str = "!NULL";

// ---------------------------------------------------------------------------
// 文字列の読み書き
// ---------------------------------------------------------------------------

/// 文字列の \t \n \r \\ をもどす（ほかの「\」はそのまま）
pub fn unescape(s: &str) -> String {
    if !s.contains('\\') {
        return s.to_string();
    }
    let cs: Vec<char> = s.chars().collect();
    let mut out = String::new();
    let mut i = 0;
    while i < cs.len() {
        if cs[i] == '\\' && i + 1 < cs.len() && matches!(cs[i + 1], 't' | 'n' | 'r' | '\\') {
            out.push(match cs[i + 1] {
                't' => '\t',
                'n' => '\n',
                'r' => '\r',
                _ => '\\',
            });
            i += 2;
        } else {
            out.push(cs[i]);
            i += 1;
        }
    }
    out
}

/// 文字列の「\」・タブ・改行を書き換える
pub fn escape(s: &str) -> String {
    s.replace('\\', "\\\\")
        .replace('\t', "\\t")
        .replace('\n', "\\n")
        .replace('\r', "\\r")
}

/// 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る。要素の「\」はまだ外さない
fn split_unescaped(s: &str, sep: char) -> Vec<String> {
    let cs: Vec<char> = s.chars().collect();
    let mut parts = Vec::new();
    let mut cur = String::new();
    let mut i = 0;
    while i < cs.len() {
        let c = cs[i];
        if c == '\\' && i + 1 < cs.len() {
            cur.push(c);
            cur.push(cs[i + 1]);
            i += 2;
        } else if c == sep {
            parts.push(std::mem::take(&mut cur));
            i += 1;
        } else {
            cur.push(c);
            i += 1;
        }
    }
    parts.push(cur);
    parts
}

fn cell_unescape(s: &str) -> String {
    let cs: Vec<char> = s.chars().collect();
    let mut out = String::new();
    let mut i = 0;
    while i < cs.len() {
        if cs[i] == '\\' && i + 1 < cs.len() && matches!(cs[i + 1], ';' | '|' | '\\' | 't' | 'n' | 'r') {
            out.push(match cs[i + 1] {
                't' => '\t',
                'n' => '\n',
                'r' => '\r',
                c => c,
            });
            i += 2;
        } else {
            out.push(cs[i]);
            i += 1;
        }
    }
    out
}

fn cell_escape(s: &str) -> String {
    s.replace('\\', "\\\\")
        .replace(';', "\\;")
        .replace('|', "\\|")
        .replace('\t', "\\t")
        .replace('\n', "\\n")
        .replace('\r', "\\r")
}

fn parse_table(s: &str) -> Vec<Vec<String>> {
    if s.is_empty() {
        return Vec::new();
    }
    split_unescaped(s, ';')
        .iter()
        .map(|r| split_unescaped(r, '|').iter().map(|c| cell_unescape(c)).collect())
        .collect()
}

/// 表の書き方にする（行は `;`、列は `|`）
pub fn format_table(rows: &[Vec<String>]) -> String {
    rows.iter()
        .map(|r| r.iter().map(|c| cell_escape(c)).collect::<Vec<_>>().join("|"))
        .collect::<Vec<_>>()
        .join(";")
}

pub fn format_bytes(b: &[u8]) -> String {
    b.iter().map(|x| format!("{:02x}", x)).collect()
}

// ---------------------------------------------------------------------------
// 値の読み取り
// ---------------------------------------------------------------------------

fn is_leap(y: i32) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

fn parse_int(s: &str) -> Result<i64, E> {
    let digits = s.strip_prefix('-').unwrap_or(s);
    if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
        return Err(E::proto(format!("整数ではありません: {}", s)));
    }
    s.parse::<i64>()
        .map_err(|_| E::proto(format!("整数が大きすぎます: {}", s)))
}

fn parse_date(s: &str) -> Result<Val, E> {
    let b = s.as_bytes();
    let shape = b.len() == 10
        && b[4] == b'-'
        && b[7] == b'-'
        && b.iter().enumerate().all(|(i, c)| i == 4 || i == 7 || c.is_ascii_digit());
    if !shape {
        return Err(E::proto(format!("日付（YYYY-MM-DD）ではありません: {}", s)));
    }
    let y: i32 = s[0..4].parse().unwrap_or(0);
    let m: u32 = s[5..7].parse().unwrap_or(0);
    let d: u32 = s[8..10].parse().unwrap_or(0);
    let len = match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if is_leap(y) => 29,
        2 => 28,
        _ => 0,
    };
    if y < 1 || d < 1 || d > len {
        // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01）は、取り決めどおり !INVALID（!PROTOCOL ではない）
        return Err(E::invalid_code(hikarikit::com_error_codes::NO_SUCH_DATE, format!("存在しない日付です: {}", s)));
    }
    Ok(Val::Date(y, m, d))
}

fn parse_bytes(s: &str) -> Result<Vec<u8>, E> {
    if s.len() & 1 == 1 || !s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
        return Err(E::proto("16 進ではありません"));
    }
    Ok((0..s.len() / 2)
        .map(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap_or(0))
        .collect())
}

/// 型 `t`（int long string bool date enum bytes table list:型）の文字列を値にする
pub fn parse_value(t: &str, s: &str) -> Result<Val, E> {
    if let Some(item) = t.strip_prefix("list:") {
        if s.is_empty() {
            return Ok(Val::List(Vec::new()));
        }
        let mut out = Vec::new();
        for x in split_unescaped(s, '|') {
            out.push(parse_value(item, &cell_unescape(&x))?);
        }
        return Ok(Val::List(out));
    }
    match t {
        "long" => Ok(Val::Int(parse_int(s)?)),
        // int・enum は 32 ビットの整数に入る値だけを受ける（外は !PROTOCOL。docs/boundary-rules.md の 2.3）
        "int" | "enum" => {
            let n = parse_int(s)?;
            if i32::try_from(n).is_err() {
                return Err(E::proto(format!("整数の範囲を超えています: {}", s)));
            }
            Ok(Val::Int(n))
        }
        "string" => Ok(Val::Str(unescape(s))),
        "bool" => match s {
            "true" => Ok(Val::Bool(true)),
            "false" => Ok(Val::Bool(false)),
            _ => Err(E::proto(format!("true / false ではありません: {}", s))),
        },
        "date" => parse_date(s),
        "bytes" => Ok(Val::Bytes(parse_bytes(s)?)),
        "table" => Ok(Val::Table(parse_table(s))),
        _ => Err(E::proto(format!("知らない型: {}", t))),
    }
}
