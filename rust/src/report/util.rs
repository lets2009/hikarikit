//! report の内部の部品（列番号の読み取り・表の形・切れ目の段）。

use crate::report::error_codes as ec;
use crate::bizcore::{invalid, invalid_w, Res};

/// キーの数の上限
pub(crate) const KEY_MAX: usize = 8;
/// 1 ページの行数の上限
pub(crate) const PER_PAGE_MAX: i64 = 1000;

/// 半角の数字だけの空でない文字列か
pub(crate) fn digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// `1,2,3`（1 始まりの列番号）→ 一覧。重複・0・形の誤りは !INVALID@what
pub(crate) fn cols(s: &str, what: &str) -> Res<Vec<usize>> {
    if s.is_empty() {
        return Ok(Vec::new());
    }
    let mut out: Vec<usize> = Vec::new();
    for p in s.split(',') {
        if !digits(p) || p.len() > 4 {
            return Err(invalid_w(what, "列番号が不正です").with_code(ec::BAD_COLUMN_LIST));
        }
        let v: usize = p.parse().map_err(|_| invalid_w(what, "列番号が不正です").with_code(ec::BAD_COLUMN_LIST))?;
        if v < 1 {
            return Err(invalid_w(what, "列番号が不正です").with_code(ec::BAD_COLUMN_LIST));
        }
        if out.contains(&v) {
            return Err(invalid_w(what, "列番号が重複しています").with_code(ec::BAD_COLUMN_LIST));
        }
        out.push(v);
    }
    Ok(out)
}

/// 全部の行の列数が同じであること（列数を返す）
pub(crate) fn rect(rows: &[Vec<String>]) -> Res<usize> {
    if rows.is_empty() {
        return Ok(0);
    }
    let w = rows[0].len();
    if rows.iter().any(|r| r.len() != w) {
        return Err(invalid("行の列数がそろっていません").with_code(ec::RAGGED_ROWS));
    }
    if w < 1 {
        return Err(invalid("列がありません").with_code(ec::NO_COLUMNS));
    }
    Ok(w)
}

/// 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0
pub(crate) fn levels(rows: &[Vec<String>], keys: &[usize]) -> Vec<i64> {
    let mut out = Vec::with_capacity(rows.len());
    for (i, r) in rows.iter().enumerate() {
        let mut lv = 0;
        if i > 0 {
            for (j, &k) in keys.iter().enumerate() {
                if r[k - 1] != rows[i - 1][k - 1] {
                    lv = j as i64 + 1;
                    break;
                }
            }
        }
        out.push(lv);
    }
    out
}
