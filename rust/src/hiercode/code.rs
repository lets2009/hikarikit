//! hiercode.code: 階層コード。コードの定義は spec（widths・sep・pad・chars）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::hiercode::error_codes as ec;
use crate::bizcore::scaled::{need_list, need_rows, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, range_msg, spec_int, IntOpt, Res};
use crate::tree::load::load;
use std::collections::HashSet;

/// 使える区切り
const SEPS: [&str; 6] = ["", "-", ".", "/", "_", ":"];
/// spec に書ける名前
const HC_KNOWN: [&str; 4] = ["widths", "sep", "pad", "chars"];
/// 段の数の上限
const LEVEL_MAX: usize = 8;
/// 1 段の桁数の上限
const WIDTH_MAX: i64 = 6;
/// 桁数の合計の上限
const TOTAL_MAX: i64 = 24;
/// chars=alnum で使える文字
const ALNUM: &str = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

/// 読み込んだコードの定義
struct Cfg {
    w: Vec<usize>,
    sep: String,
    pad: bool,
    alnum: bool,
    k: usize,
}

/// spec を読む
fn cfg(spec: &str) -> Res<Cfg> {
    let sp = parse_spec(spec, &HC_KNOWN, &["widths"])?;
    let ws: Vec<&str> = sp.get("widths").unwrap_or("").split(',').collect();
    let bad = ws.iter().any(|w| !(w.chars().count() == 1 && w.chars().all(|c| c.is_ascii_digit()))) || ws.len() > LEVEL_MAX;
    if bad {
        return Err(invalid_w("widths", "widths の書き方が不正です").with_code(ec::BAD_WIDTHS));
    }
    let w: Vec<i64> = ws.iter().map(|x| i64::from(x.as_bytes()[0] - b'0')).collect();
    let mn = w.iter().copied().min().unwrap_or(0);
    let mx = w.iter().copied().max().unwrap_or(0);
    if mn < 1 || mx > WIDTH_MAX || w.iter().sum::<i64>() > TOTAL_MAX {
        return Err(invalid_w("widths", "widths の範囲が不正です").with_code(ec::BAD_WIDTHS));
    }
    let sep = sp.get("sep").unwrap_or("").to_string();
    if !SEPS.contains(&sep.as_str()) {
        return Err(invalid_w("sep", "sep が不正です").with_code(ec::BAD_SEP));
    }
    let pad = spec_int(&sp, "pad", IntOpt::new(0, 1, Some(0)))? == 1;
    let ch = sp.get("chars").unwrap_or("digit");
    if ch != "digit" && ch != "alnum" {
        return Err(invalid_w("chars", "chars は digit か alnum です").with_code(ec::BAD_CHARS));
    }
    let w: Vec<usize> = w.into_iter().map(|x| x as usize).collect();
    let k = w.len();
    Ok(Cfg { w, sep, pad, alnum: ch == "alnum", k })
}

/// 段の文字列が桁数 w・文字の種類に合うか
fn okseg(s: &str, w: usize, c: &Cfg) -> bool {
    s.chars().count() == w && s.chars().all(|ch| if c.alnum { ALNUM.contains(ch) } else { ch.is_ascii_digit() })
}

/// 全部 0 の段
fn zero(w: usize) -> String {
    "0".repeat(w)
}

/// コード → 段ごとの文字列のリスト。誤りは !INVALID（場所なし）
fn parse_code(code: &str, c: &Cfg) -> Res<Vec<String>> {
    if code.is_empty() {
        return Err(invalid("コードが空です").with_code(ec::CODE_EMPTY));
    }
    let parts: Vec<String> = if !c.sep.is_empty() {
        code.split(c.sep.as_str()).map(|s| s.to_string()).collect()
    } else {
        let chars: Vec<char> = code.chars().collect();
        let n = chars.len();
        let mut tot = 0usize;
        let mut cuts = Vec::new();
        for &w in &c.w {
            tot += w;
            cuts.push(tot);
        }
        let l = if c.pad {
            if n != tot {
                return Err(invalid("コードの長さが不正です").with_code(ec::BAD_CODE_LENGTH));
            }
            c.k
        } else {
            match cuts.iter().position(|&x| x == n) {
                Some(i) => i + 1,
                None => return Err(invalid("コードの長さが不正です").with_code(ec::BAD_CODE_LENGTH)),
            }
        };
        let mut parts = Vec::new();
        let mut pos = 0;
        for &w in c.w.iter().take(l) {
            parts.push(chars[pos..pos + w].iter().collect());
            pos += w;
        }
        parts
    };
    if c.pad {
        if parts.len() != c.k {
            return Err(invalid("段の数が不正です").with_code(ec::BAD_LEVEL_COUNT));
        }
    } else if parts.len() > c.k {
        return Err(invalid("段の数が不正です").with_code(ec::BAD_LEVEL_COUNT));
    }
    for (i, s) in parts.iter().enumerate() {
        if !okseg(s, c.w[i], c) {
            return Err(invalid("段の書き方が不正です").with_code(ec::BAD_SEGMENT));
        }
    }
    let mut segs = parts;
    if c.pad {
        while !segs.is_empty() && segs[segs.len() - 1] == zero(c.w[segs.len() - 1]) {
            segs.pop();
        }
    }
    if segs.is_empty() {
        return Err(invalid("コードが全部 0 です").with_code(ec::ZERO_SEGMENT));
    }
    for (i, s) in segs.iter().enumerate() {
        if *s == zero(c.w[i]) {
            return Err(invalid("段が 0 です").with_code(ec::ZERO_SEGMENT));
        }
    }
    Ok(segs)
}

/// 段のリスト → コード（pad なら残りの段を 0 で埋める）
fn fmt_code(segs: &[String], c: &Cfg) -> String {
    let mut parts: Vec<String> = segs.to_vec();
    if c.pad {
        for &w in c.w.iter().skip(parts.len()) {
            parts.push(zero(w));
        }
    }
    parts.join(&c.sep)
}

/// 段の文字列 → 番号（chars=alnum は 36 進）
fn segval(s: &str, c: &Cfg) -> i64 {
    let base: i64 = if c.alnum { 36 } else { 10 };
    s.chars().fold(0i64, |a, ch| a * base + ALNUM.find(ch).unwrap_or(0) as i64)
}

/// 番号（1 以上）→ 段の文字列（桁数 w に 0 埋め）。桁数を超えれば !RANGE
fn segstr(v: i64, w: usize, c: &Cfg) -> Res<String> {
    // v は 1 以上（呼び出し側が順番か最大値＋1 から作る）
    let s = if c.alnum {
        let digs: Vec<u8> = ALNUM.as_bytes().to_vec();
        let mut out = Vec::new();
        let mut x = v;
        while x > 0 {
            out.push(digs[(x % 36) as usize]);
            x /= 36;
        }
        out.reverse();
        String::from_utf8_lossy(&out).into_owned()
    } else {
        v.to_string()
    };
    if s.len() > w {
        return Err(range_msg("段の桁数に入りません").with_code(ec::SEGMENT_OVERFLOW));
    }
    Ok(format!("{}{}", "0".repeat(w - s.len()), s))
}

/// hiercode.code.validate: コードが定義に合うか（定義の誤りはエラー）
pub fn validate(code: &str, spec: &str) -> Res<bool> {
    validate_body(code, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_VALIDATE, &[&code, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn validate_body(code: &str, spec: &str) -> Res<bool> {
    let c = cfg(spec)?;
    // parse_code の失敗はすべて場所なしの INVALID（コードが定義に合わない）
    Ok(parse_code(code, &c).is_ok())
}

/// hiercode.code.level: コードの段の数
pub fn level(code: &str, spec: &str) -> Res<i64> {
    level_body(code, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_LEVEL, &[&code, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn level_body(code: &str, spec: &str) -> Res<i64> {
    let c = cfg(spec)?;
    Ok(parse_code(code, &c)?.len() as i64)
}

/// hiercode.code.segments: コードを段に分ける
pub fn segments(code: &str, spec: &str) -> Res<Vec<String>> {
    segments_body(code, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_SEGMENTS, &[&code, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn segments_body(code: &str, spec: &str) -> Res<Vec<String>> {
    let c = cfg(spec)?;
    parse_code(code, &c)
}

/// hiercode.code.join: 段をつないでコードにする
pub fn join(segments: &[String], spec: &str) -> Res<String> {
    join_body(segments, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_JOIN, &[&segments, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn join_body(segments: &[String], spec: &str) -> Res<String> {
    let c = cfg(spec)?;
    need_list(segments.len(), N_MAX)?;
    if segments.is_empty() || segments.len() > c.k {
        return Err(invalid("段の数が不正です").with_code(ec::BAD_LEVEL_COUNT));
    }
    for (i, s) in segments.iter().enumerate() {
        if !okseg(s, c.w[i], &c) || *s == zero(c.w[i]) {
            return Err(invalid("段の書き方が不正です").with_code(ec::BAD_SEGMENT));
        }
    }
    Ok(fmt_code(segments, &c))
}

/// hiercode.code.parent: 親のコード（最上位なら None）
pub fn parent(code: &str, spec: &str) -> Res<Option<String>> {
    parent_body(code, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_PARENT, &[&code, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parent_body(code: &str, spec: &str) -> Res<Option<String>> {
    let c = cfg(spec)?;
    let segs = parse_code(code, &c)?;
    if segs.len() == 1 {
        return Ok(None);
    }
    Ok(Some(fmt_code(&segs[..segs.len() - 1], &c)))
}

/// hiercode.code.ancestors: 祖先のコード（近い親から最上位へ）
pub fn ancestors(code: &str, spec: &str) -> Res<Vec<String>> {
    ancestors_body(code, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_ANCESTORS, &[&code, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn ancestors_body(code: &str, spec: &str) -> Res<Vec<String>> {
    let c = cfg(spec)?;
    let segs = parse_code(code, &c)?;
    Ok((1..segs.len()).rev().map(|k| fmt_code(&segs[..k], &c)).collect())
}

/// hiercode.code.is_ancestor: a が b の真の祖先か
pub fn is_ancestor(a: &str, b: &str, spec: &str) -> Res<bool> {
    is_ancestor_body(a, b, spec)
        .map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_IS_ANCESTOR, &[&a, &b, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_ancestor_body(a: &str, b: &str, spec: &str) -> Res<bool> {
    let c = cfg(spec)?;
    let sa = parse_code(a, &c)?;
    let sb = parse_code(b, &c)?;
    Ok(sa.len() < sb.len() && sb[..sa.len()] == sa[..])
}

/// hiercode.code.sort: コードを段ごとの順に並べる（同じなら元の順）
pub fn sort(codes: &[String], spec: &str) -> Res<Vec<String>> {
    sort_body(codes, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_SORT, &[&codes, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn sort_body(codes: &[String], spec: &str) -> Res<Vec<String>> {
    let c = cfg(spec)?;
    need_list(codes.len(), N_MAX)?;
    let mut keyed: Vec<(Vec<String>, usize)> = Vec::with_capacity(codes.len());
    for (i, x) in codes.iter().enumerate() {
        keyed.push((parse_code(x, &c)?, i));
    }
    keyed.sort();
    Ok(keyed.into_iter().map(|(_, i)| codes[i].clone()).collect())
}

/// hiercode.code.to_table: コードの一覧 → 子|親の表
pub fn to_table(codes: &[String], spec: &str) -> Res<Vec<Vec<String>>> {
    to_table_body(codes, spec).map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_TO_TABLE, &[&codes, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_table_body(codes: &[String], spec: &str) -> Res<Vec<Vec<String>>> {
    let c = cfg(spec)?;
    need_list(codes.len(), N_MAX)?;
    let mut out = Vec::with_capacity(codes.len());
    for x in codes {
        let segs = parse_code(x, &c)?;
        let p = if segs.len() > 1 { fmt_code(&segs[..segs.len() - 1], &c) } else { String::new() };
        out.push(vec![x.clone(), p]);
    }
    Ok(out)
}

/// hiercode.code.from_table: 親子の表 → コードを振った表（id|コード）
pub fn from_table(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    from_table_body(table, spec)
        .map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_FROM_TABLE, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn from_table_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    let c = cfg(spec)?;
    need_rows(table.len(), N_MAX)?;
    let t = load(table, false)?;
    let mut out = Vec::new();
    let mut stack: Vec<(usize, i64, Vec<String>)> = Vec::new();
    for i in (0..t.roots.len()).rev() {
        stack.push((t.roots[i], i as i64 + 1, Vec::new()));
    }
    while let Some((k, no, psegs)) = stack.pop() {
        let l = psegs.len() + 1;
        if l > c.k {
            return Err(range_msg("段の数が多すぎます").with_code(ec::TOO_MANY_LEVELS));
        }
        let mut segs = psegs;
        segs.push(segstr(no, c.w[l - 1], &c)?);
        out.push(vec![t.ids[k].to_string(), fmt_code(&segs, &c)]);
        let ch = &t.kids[k];
        for i in (0..ch.len()).rev() {
            stack.push((ch[i], i as i64 + 1, segs.clone()));
        }
    }
    Ok(out)
}

/// hiercode.code.next_sibling: 親の下で次に使える兄弟のコード。fill=0 は最大の次・fill=1 は空いている最小
pub fn next_sibling(codes: &[String], parent: &str, spec: &str, fill: i64) -> Res<String> {
    next_sibling_body(codes, parent, spec, fill)
        .map_err(|e| e.look(crate::hiercode::error_codes::LOOK_CODE_NEXT_SIBLING, &[&codes, &parent, &spec, &fill]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn next_sibling_body(codes: &[String], parent: &str, spec: &str, fill: i64) -> Res<String> {
    let c = cfg(spec)?;
    if !(0..=1).contains(&fill) {
        return Err(invalid("fill は 0 か 1 です").with_code(com::BAD_ENUM));
    }
    need_list(codes.len(), N_MAX)?;
    let mut cs = Vec::with_capacity(codes.len());
    for x in codes {
        cs.push(parse_code(x, &c)?);
    }
    let psegs = if parent.is_empty() { Vec::new() } else { parse_code(parent, &c)? };
    let l = psegs.len() + 1;
    if l > c.k {
        return Err(range_msg("段の数が多すぎます").with_code(ec::TOO_MANY_LEVELS));
    }
    let mut used: HashSet<i64> = HashSet::new();
    for s in &cs {
        if s.len() == l && s[..l - 1] == psegs[..] {
            used.insert(segval(&s[l - 1], &c));
        }
    }
    let v = if fill == 0 {
        used.iter().copied().max().unwrap_or(0) + 1
    } else {
        let mut v = 1;
        while used.contains(&v) {
            v += 1;
        }
        v
    };
    let mut all = psegs;
    all.push(segstr(v, c.w[l - 1], &c)?);
    Ok(fmt_code(&all, &c))
}
