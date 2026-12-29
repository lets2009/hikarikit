//! report.format: 表示の整え（同じ値の空白化・表示幅・桁そろえ・金額の書式）。

use crate::com_error_detail::Look;
use crate::report::error_codes as ec;
use super::util::{cols, rect};
use crate::bizcore::scaled::{fmt_dec, need_rows, parse_dec, N_MAX};
use crate::bizcore::{invalid, parse_spec, range_msg, spec_int, IntOpt, Res};

const BLANK_KNOWN: [&str; 3] = ["cols", "mode", "starts"];
const FW_DIGIT: [char; 10] = ['０', '１', '２', '３', '４', '５', '６', '７', '８', '９'];

/// 1 文字の表示幅（制御文字は !INVALID・半角は 1・それ以外は 2）
fn cp_width(ch: char) -> Res<i64> {
    let o = ch as u32;
    if o < 0x20 || o == 0x7F {
        return Err(invalid("制御文字は幅を決められません").with_code(ec::CONTROL_CHAR));
    }
    if (0x20..=0x7E).contains(&o) || (0xFF61..=0xFF9F).contains(&o) {
        return Ok(1);
    }
    Ok(2)
}

/// 文字列の表示幅
fn width(s: &str) -> Res<i64> {
    let mut t = 0;
    for c in s.chars() {
        t += cp_width(c)?;
    }
    Ok(t)
}

/// lo〜hi の外は !INVALID
fn need_range(v: i64, lo: i64, hi: i64, code: &'static str) -> Res<i64> {
    if v < lo || v > hi {
        return Err(invalid("範囲の外です").with_code(code));
    }
    Ok(v)
}

/// report.format.blank_repeats: 上と同じ値の欄を空白にする
pub fn blank_repeats(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    blank_repeats_body(table, spec)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_FORMAT_BLANK_REPEATS, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn blank_repeats_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let rows = table;
    let sp = parse_spec(spec, &BLANK_KNOWN, &[])?;
    let cs = cols(sp.get("cols").unwrap_or(""), "cols")?;
    let mode = spec_int(&sp, "mode", IntOpt::new(0, 1, Some(0)))?;
    let st = cols(sp.get("starts").unwrap_or(""), "starts")?;
    let w = rect(rows)?;
    if cs.iter().any(|&c| c > w) {
        return Err(invalid("列番号が列数を超えています").with_code(ec::COLUMN_OUT_OF_TABLE));
    }
    let mut out = Vec::with_capacity(rows.len());
    for (i, r) in rows.iter().enumerate() {
        let mut row = r.clone();
        if i > 0 && !st.contains(&(i + 1)) {
            let prev = &rows[i - 1];
            let mut same = true;
            for &c in &cs {
                let eq = r[c - 1] == prev[c - 1];
                if mode == 0 {
                    same = same && eq;
                    if same {
                        row[c - 1] = String::new();
                    }
                } else if eq {
                    row[c - 1] = String::new();
                }
            }
        }
        out.push(row);
    }
    Ok(out)
}

/// report.format.display_width: 表示幅（半角 1・全角 2）
pub fn display_width(text: &str) -> Res<i64> {
    display_width_body(text).map_err(|e| e.look(crate::report::error_codes::LOOK_FORMAT_DISPLAY_WIDTH, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn display_width_body(text: &str) -> Res<i64> {
    width(text)
}

/// report.format.fit: 指定の幅に収める（左・右・中央そろえ。あふれは !RANGE か切り詰め）
pub fn fit(text: &str, width_: i64, align: i64, overflow: i64) -> Res<String> {
    fit_body(text, width_, align, overflow)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_FORMAT_FIT, &[&text, &width_, &align, &overflow]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fit_body(text: &str, width_: i64, align: i64, overflow: i64) -> Res<String> {
    let w = need_range(width_, 0, 1000, ec::BAD_WIDTH)?;
    let al = need_range(align, 0, 2, crate::com_error_codes::BAD_ENUM)?;
    let ov = need_range(overflow, 0, 1, crate::com_error_codes::BAD_ENUM)?;
    let mut tw = width(text)?;
    let mut body = text.to_string();
    if tw > w {
        if ov == 0 {
            return Err(range_msg("幅に入りません").with_code(ec::TEXT_TOO_WIDE));
        }
        let mut cut = String::new();
        let mut acc = 0;
        for ch in text.chars() {
            let cw = cp_width(ch)?;
            if acc + cw > w {
                break;
            }
            cut.push(ch);
            acc += cw;
        }
        body = cut;
        tw = acc;
    }
    let extra = (w - tw) as usize;
    Ok(match al {
        0 => format!("{}{}", body, " ".repeat(extra)),
        1 => format!("{}{}", " ".repeat(extra), body),
        _ => {
            let left = extra / 2;
            format!("{}{}{}", " ".repeat(left), body, " ".repeat(extra - left))
        }
    })
}

/// report.format.amount: 金額の書式（カンマ・全角・負の書き方・桁そろえ）
pub fn amount(value: &str, width_: i64, neg_style: i64, comma: bool, fullwidth: bool) -> Res<String> {
    amount_body(value, width_, neg_style, comma, fullwidth)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_FORMAT_AMOUNT, &[&value, &width_, &neg_style, &comma, &fullwidth]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn amount_body(value: &str, width_: i64, neg_style: i64, comma: bool, fullwidth: bool) -> Res<String> {
    let (m, sc) = parse_dec(value)?;
    let w = need_range(width_, 0, 1000, ec::BAD_WIDTH)?;
    let ns = need_range(neg_style, 0, 4, crate::com_error_codes::BAD_ENUM)?;
    let neg = m < 0;
    let body = fmt_dec(m.abs(), sc);
    let (ip0, fp) = match body.find('.') {
        Some(i) => (&body[..i], &body[i + 1..]),
        None => (body.as_str(), ""),
    };
    let mut ip = ip0.to_string();
    if comma {
        let b = ip.as_bytes();
        let mut g: Vec<&str> = Vec::new();
        let mut end = b.len();
        while end > 3 {
            g.push(&ip[end - 3..end]);
            end -= 3;
        }
        g.push(&ip[..end]);
        g.reverse();
        ip = g.join(",");
    }
    let mut s = if fp.is_empty() { ip } else { format!("{}.{}", ip, fp) };
    if fullwidth {
        s = s
            .chars()
            .map(|ch| match ch {
                ',' => '，',
                '.' => '．',
                d => FW_DIGIT[(d as u8 - b'0') as usize],
            })
            .collect();
    }
    if neg {
        s = match ns {
            0 => format!("{}{}", if fullwidth { "－" } else { "-" }, s),
            1 => format!("▲{}", s),
            2 => format!("△{}", s),
            3 => {
                if fullwidth {
                    format!("（{}）", s)
                } else {
                    format!("({})", s)
                }
            }
            _ => format!("{}{}", s, if fullwidth { "－" } else { "-" }),
        };
    }
    let tw = width(&s)?;
    if tw > w && w > 0 {
        return Err(range_msg("幅に入りません").with_code(ec::TEXT_TOO_WIDE));
    }
    if w > 0 {
        let unit = if fullwidth { 2 } else { 1 };
        let k = ((w - tw) / unit) as usize;
        let pad = if fullwidth { "　" } else { " " };
        s = format!("{}{}", pad.repeat(k), s);
        if (w - tw) % unit != 0 {
            s = format!(" {}", s);
        }
    }
    Ok(s)
}
