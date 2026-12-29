//! 文字の整え（`text_check.clean.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use super::kind::is_ctl;
use super::*;

const BOM_CHAR: char = '\u{FEFF}';

fn is_ws(o: u32, scope: i64) -> bool {
    if scope == 0 {
        return matches!(o, 0x20 | 0x3000 | 0xA0 | 0x09);
    }
    matches!(o, 0x09..=0x0D | 0x20 | 0x85 | 0xA0 | 0x1680 | 0x2028 | 0x2029 | 0x202F | 0x205F | 0x3000)
        || (0x2000..=0x200A).contains(&o)
}

fn check_scope(scope: i64) -> Res<()> {
    if scope != 0 && scope != 1 {
        return Err(invalid("空白の範囲の番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(())
}

/// 前後の空白を取り除く。scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。mode 0 両端・1 前だけ・2 後ろだけ
pub fn trim(s: &str, scope: i64, mode: i64) -> Res<String> {
    trim_body(s, scope, mode)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_CLEAN_TRIM, &[&s, &scope, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn trim_body(s: &str, scope: i64, mode: i64) -> Res<String> {
    check_scope(scope)?;
    if !(0..=2).contains(&mode) {
        return Err(invalid("取り除く側の番号が不正です").with_code(com::BAD_ENUM));
    }
    let rs: Vec<char> = s.chars().collect();
    let (mut a, mut b) = (0, rs.len());
    if mode == 0 || mode == 1 {
        while a < b && is_ws(rs[a] as u32, scope) {
            a += 1;
        }
    }
    if mode == 0 || mode == 2 {
        while b > a && is_ws(rs[b - 1] as u32, scope) {
            b -= 1;
        }
    }
    Ok(rs[a..b].iter().collect())
}

/// 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す
pub fn squeeze_spaces(s: &str, scope: i64, keep: i64) -> Res<String> {
    squeeze_spaces_body(s, scope, keep)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_CLEAN_SQUEEZE_SPACES, &[&s, &scope, &keep]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn squeeze_spaces_body(s: &str, scope: i64, keep: i64) -> Res<String> {
    check_scope(scope)?;
    if keep != 0 && keep != 1 {
        return Err(invalid("残し方の番号が不正です").with_code(com::BAD_ENUM));
    }
    let rs: Vec<char> = s.chars().collect();
    let mut out = String::new();
    let mut i = 0;
    while i < rs.len() {
        if is_ws(rs[i] as u32, scope) {
            let mut j = i;
            while j < rs.len() && is_ws(rs[j] as u32, scope) {
                j += 1;
            }
            out.push(if keep == 0 { ' ' } else { rs[i] });
            i = j;
        } else {
            out.push(rs[i]);
            i += 1;
        }
    }
    Ok(out)
}

/// CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない
pub fn normalize_newline(s: &str, style: i64) -> Res<String> {
    normalize_newline_body(s, style)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_CLEAN_NORMALIZE_NEWLINE, &[&s, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_newline_body(s: &str, style: i64) -> Res<String> {
    if !(0..=2).contains(&style) {
        return Err(invalid("改行の番号が不正です").with_code(com::BAD_ENUM));
    }
    let nl = ["\r\n", "\n", "\r"][style as usize];
    let rs: Vec<char> = s.chars().collect();
    let mut b = String::new();
    let mut i = 0;
    while i < rs.len() {
        match rs[i] {
            '\r' => {
                b.push_str(nl);
                if i + 1 < rs.len() && rs[i + 1] == '\n' {
                    i += 2;
                } else {
                    i += 1;
                }
            }
            '\n' => {
                b.push_str(nl);
                i += 1;
            }
            c => {
                b.push(c);
                i += 1;
            }
        }
    }
    Ok(b)
}

/// 先頭が U+FEFF か
pub fn has_bom(s: &str) -> Res<bool> {
    Ok(s.starts_with(BOM_CHAR))
}

/// 先頭の U+FEFF を 1 つだけ取り除く
pub fn strip_bom(s: &str) -> Res<String> {
    Ok(s.strip_prefix(BOM_CHAR).unwrap_or(s).to_string())
}

/// 先頭が U+FEFF でなければ付ける
pub fn add_bom(s: &str) -> Res<String> {
    if s.starts_with(BOM_CHAR) {
        return Ok(s.to_string());
    }
    Ok(format!("{}{}", BOM_CHAR, s))
}

/// find_control と同じ種類の文字を取り除く
pub fn remove_control(s: &str, flags: i64) -> Res<String> {
    remove_control_body(s, flags)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_CLEAN_REMOVE_CONTROL, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn remove_control_body(s: &str, flags: i64) -> Res<String> {
    flags_ok(flags, 15)?;
    Ok(s.chars().filter(|&c| !is_ctl(c as u32, flags)).collect())
}
