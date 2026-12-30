//! spec（`名前=値;名前=値`）の読み取り（説明書_共通部品モジュール.md §4）。

use crate::bizcore::error_codes as ec;
use super::error::{invalid_w, Res};
use super::num::parse_ascii_int;

/// spec を読んだ結果（書いた順の 名前 → 値）
#[derive(Debug, Clone, Default)]
pub struct Spec {
    items: Vec<(String, String)>,
}

/// spec を読む（書き方の誤りの場所は `spec`）。空の文字列は空の指定。空の要素（`;;`・末尾の `;`）は読み飛ばす。
/// 空白は取り除かない。`=` の無い要素・名前が空は !INVALID@spec。知らない名前・同じ名前が 2 回は !INVALID@名前。
/// required の名前が無ければ !INVALID@名前
pub fn parse_spec(text: &str, allowed: &[&str], required: &[&str]) -> Res<Spec> {
    parse_spec_at(text, allowed, required, "spec")
}

/// parse_spec で、書き方の誤りの場所を where にする
pub fn parse_spec_at(text: &str, allowed: &[&str], required: &[&str], location: &str) -> Res<Spec> {
    let mut out = Spec::default();
    if !text.is_empty() {
        for part in text.split(';') {
            if part.is_empty() {
                continue;
            }
            let i = match part.find('=') {
                Some(i) if i > 0 => i,
                _ => return Err(invalid_w(location, "spec の書き方が不正です").with_code(ec::SPEC_SYNTAX)),
            };
            let (name, value) = (&part[..i], &part[i + 1..]);
            if !allowed.contains(&name) {
                return Err(invalid_w(name, "spec の名前が不正です").with_code(ec::SPEC_UNKNOWN_NAME));
            }
            if out.has(name) {
                return Err(invalid_w(name, "spec の名前が不正です").with_code(ec::SPEC_UNKNOWN_NAME));
            }
            out.items.push((name.to_string(), value.to_string()));
        }
    }
    for name in required {
        if !out.has(name) {
            return Err(invalid_w(name, "spec に必要な名前がありません").with_code(ec::SPEC_MISSING_NAME));
        }
    }
    Ok(out)
}

impl Spec {
    /// 名前が指定されているか
    pub fn has(&self, name: &str) -> bool {
        self.items.iter().any(|(n, _)| n == name)
    }

    /// 値（無ければ None）
    pub fn get(&self, name: &str) -> Option<&str> {
        self.items.iter().find(|(n, _)| n == name).map(|(_, v)| v.as_str())
    }

    /// 書いた順の名前
    pub fn names(&self) -> Vec<&str> {
        self.items.iter().map(|(n, _)| n.as_str()).collect()
    }
}

/// spec_int の範囲・既定値。lo・hi・default が None なら無し。default が None で名前が無ければ !INVALID@名前。
/// range_is_error なら hi を超えたときだけ !RANGE
#[derive(Debug, Clone, Copy, Default)]
pub struct IntOpt {
    pub lo: Option<i64>,
    pub hi: Option<i64>,
    pub default: Option<i64>,
    pub range_is_error: bool,
}

impl IntOpt {
    /// 範囲 [lo, hi]・既定値 default（None なら必須）
    pub fn new(lo: i64, hi: i64, default: Option<i64>) -> IntOpt {
        IntOpt {
            lo: Some(lo),
            hi: Some(hi),
            default,
            range_is_error: false,
        }
    }
}

/// spec の整数。形・範囲の誤りは !INVALID@名前
pub fn spec_int(s: &Spec, name: &str, o: IntOpt) -> Res<i64> {
    match s.get(name) {
        None => o.default.ok_or_else(|| invalid_w(name, "spec に必要な名前がありません").with_code(ec::SPEC_MISSING_NAME)),
        Some(v) => parse_ascii_int(v, o.lo, o.hi, Some(name), o.range_is_error),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spec() {
        let s = parse_spec("a=1;;b=x;", &["a", "b"], &["a"]).unwrap();
        assert_eq!(s.get("a"), Some("1"));
        assert_eq!(s.names(), vec!["a", "b"]);
        assert_eq!(parse_spec("a", &["a"], &[]).unwrap_err().code(), "!INVALID@spec");
        assert_eq!(parse_spec("c=1", &["a"], &[]).unwrap_err().code(), "!INVALID@c");
        assert_eq!(parse_spec("a=1;a=2", &["a"], &[]).unwrap_err().code(), "!INVALID@a");
        assert_eq!(parse_spec("", &["a"], &["a"]).unwrap_err().code(), "!INVALID@a");
        assert_eq!(spec_int(&s, "a", IntOpt::new(0, 5, None)), Ok(1));
        assert_eq!(spec_int(&s, "b", IntOpt::new(0, 5, None)).unwrap_err().code(), "!INVALID@b");
    }
}
