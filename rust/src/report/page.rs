//! report.page: 改ページ（ページの先頭行・ページ番号・ページごとの繰越）。

use crate::com_error_detail::Look;
use crate::report::error_codes as ec;
use super::util::{KEY_MAX, PER_PAGE_MAX};
use crate::bizcore::scaled::{ck128, fmt_dec, need_list, parse_dec, rescale, N_MAX};
use crate::bizcore::{invalid, parse_spec, range_msg, spec_int, IntOpt, Res, Spec};

const PAGE_KNOWN: [&str; 3] = ["head", "keep", "newpage"];

/// 行の種類（D・G・S1〜S8）の確かめ
fn check_kinds(ks: &[String]) -> Res<()> {
    for k in ks {
        let cs: Vec<char> = k.chars().collect();
        let ok = k == "D" || k == "G" || (cs.len() == 2 && cs[0] == 'S' && ('1'..='8').contains(&cs[1]));
        if !ok {
            return Err(invalid("行の種類が不正です").with_code(ec::BAD_ROW_KIND));
        }
    }
    Ok(())
}

/// 各ページの先頭の行（0 始まり）
fn page_starts(kinds: &[String], per_page: i64, sp: &Spec) -> Res<Vec<usize>> {
    let head = spec_int(sp, "head", IntOpt::new(0, PER_PAGE_MAX, Some(0)))?;
    let keep = spec_int(sp, "keep", IntOpt::new(0, 1, Some(1)))?;
    let newpage = spec_int(sp, "newpage", IntOpt::new(0, KEY_MAX as i64, Some(0)))?;
    let cap = per_page - head;
    if cap < 1 {
        return Err(crate::bizcore::invalid_w("head", "見出しの行数が 1 ページの行数以上です").with_code(ec::HEAD_TOO_LARGE));
    }
    let n = kinds.len();
    let mut starts = Vec::new();
    if n == 0 {
        return Ok(starts);
    }
    let mut page_start = 0usize;
    starts.push(0);
    let mut forced = false;
    for i in 0..n {
        if i > page_start {
            let cnt = (i - page_start) as i64;
            let mut newp = false;
            let mut j = i;
            if forced {
                newp = true;
            } else if cnt >= cap {
                newp = true;
                if keep == 1 && kinds[i] != "D" {
                    let mut t = i;
                    while t > page_start + 1 && kinds[t] != "D" {
                        t -= 1;
                    }
                    if kinds[t] == "D" {
                        j = t;
                    }
                }
            }
            if newp {
                starts.push(j);
                page_start = j;
            }
        }
        let b = kinds[i].as_bytes();
        forced = newpage > 0 && b[0] == b'S' && (b[1] - b'0') as i64 <= newpage;
    }
    Ok(starts)
}

/// 1 ページの行数の確かめ（1 未満は !INVALID・1000 超は !RANGE）
fn check_per_page(v: i64) -> Res<i64> {
    if v < 1 {
        return Err(invalid("1 ページの行数は 1 以上です").with_code(ec::PER_PAGE_TOO_SMALL));
    }
    if v > PER_PAGE_MAX {
        return Err(range_msg("1 ページの行数は 1000 までです").with_code(ec::PER_PAGE_TOO_LARGE));
    }
    Ok(v)
}

/// report.page.breaks: 各ページの先頭の行番号（1 始まり）
pub fn breaks(kinds: &[String], per_page: i64, spec: &str) -> Res<Vec<i64>> {
    breaks_body(kinds, per_page, spec)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_PAGE_BREAKS, &[&kinds, &per_page, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn breaks_body(kinds: &[String], per_page: i64, spec: &str) -> Res<Vec<i64>> {
    need_list(kinds.len(), N_MAX)?;
    check_kinds(kinds)?;
    let pp = check_per_page(per_page)?;
    let sp = parse_spec(spec, &PAGE_KNOWN, &[])?;
    Ok(page_starts(kinds, pp, &sp)?.iter().map(|&s| s as i64 + 1).collect())
}

/// report.page.numbers: 各行のページ番号（1 始まり）
pub fn numbers(kinds: &[String], per_page: i64, spec: &str) -> Res<Vec<i64>> {
    numbers_body(kinds, per_page, spec)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_PAGE_NUMBERS, &[&kinds, &per_page, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn numbers_body(kinds: &[String], per_page: i64, spec: &str) -> Res<Vec<i64>> {
    need_list(kinds.len(), N_MAX)?;
    check_kinds(kinds)?;
    let pp = check_per_page(per_page)?;
    let sp = parse_spec(spec, &PAGE_KNOWN, &[])?;
    let starts = page_starts(kinds, pp, &sp)?;
    let mut out = Vec::with_capacity(kinds.len());
    let mut pg = 0i64;
    let mut nxt = 0usize;
    for i in 0..kinds.len() {
        while nxt < starts.len() && starts[nxt] <= i {
            pg += 1;
            nxt += 1;
        }
        out.push(pg);
    }
    Ok(out)
}

/// report.page.carry: ページごとの前頁繰越・当頁計・次頁繰越
pub fn carry(amounts: &[String], pages: &[i64]) -> Res<Vec<Vec<String>>> {
    carry_body(amounts, pages).map_err(|e| e.look(crate::report::error_codes::LOOK_PAGE_CARRY, &[&amounts, &pages]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn carry_body(amounts: &[String], pages: &[i64]) -> Res<Vec<Vec<String>>> {
    need_list(amounts.len(), N_MAX)?;
    need_list(pages.len(), N_MAX)?;
    if amounts.len() != pages.len() {
        return Err(invalid("件数が違います").with_code(ec::COUNT_MISMATCH));
    }
    if pages.is_empty() {
        return Ok(Vec::new());
    }
    if pages[0] != 1 || pages.windows(2).any(|w| !(0..=1).contains(&(w[1] as i128 - w[0] as i128))) {
        return Err(invalid("ページ番号は 1 から 0 か 1 ずつ増えます").with_code(ec::BAD_PAGE_NUMBERS));
    }
    let mut parsed: Vec<Option<(i64, usize)>> = Vec::with_capacity(amounts.len());
    for a in amounts {
        parsed.push(if a.is_empty() { None } else { Some(parse_dec(a)?) });
    }
    let s = parsed.iter().flatten().map(|p| p.1).max().unwrap_or(0);
    let mut xs = Vec::with_capacity(parsed.len());
    for pr in &parsed {
        xs.push(match pr {
            Some((m, s0)) => rescale(*m, *s0, s)?,
            None => 0,
        });
    }
    let npage = pages[pages.len() - 1] as usize;
    let mut tot = vec![0i128; npage + 1];
    for (p, x) in pages.iter().zip(xs.iter()) {
        tot[*p as usize] += *x as i128;
    }
    let mut out = Vec::with_capacity(npage);
    let mut cin: i128 = 0;
    for (p, t) in tot.iter().enumerate().skip(1) {
        let cout = cin + t;
        out.push(vec![p.to_string(), fmt_dec(ck128(cin)?, s), fmt_dec(ck128(*t)?, s), fmt_dec(ck128(cout)?, s)]);
        cin = cout;
    }
    Ok(out)
}
