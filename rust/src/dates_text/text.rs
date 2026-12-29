//! 日付・年月の読み書き（関数 id `dates.text.*`）。

use crate::com_error_detail::{Lit, Look};
use crate::dates_calc::error_codes as cec;
use crate::com_error_codes as com;
use crate::dates::error_codes as dec;
use crate::dates_text::error_codes as ec;
use crate::dates_calc::base::{
    date_of, dim, era_parts, fmt_ym, from_ord, invalid, iso_wd, ord_of, parse_error, parse_ym, range_error_code, to_ord,
    ERAS, WAREKI_MAX_ORD, WAREKI_MIN_ORD, WD_EN, WD_EN3, WD_KANJI,
};
use crate::dates_calc::{Date, DateError};

type R<T> = Result<T, DateError>;

/// format_range の書式: 2026年4月1日〜2027年3月31日
pub const RANGE_SEIREKI: i64 = 0;
/// format_range の書式: 2026年4月1日〜30日（同じ年・月を省く）
pub const RANGE_SEIREKI_SHORT: i64 = 1;
/// format_range の書式: 令和8年4月1日〜令和9年3月31日
pub const RANGE_WAREKI: i64 = 2;
/// format_range の書式: 和暦で同じ年・月を省く
pub const RANGE_WAREKI_SHORT: i64 = 3;
/// format_year_month の書式: 2026年12月
pub const YM_SEIREKI: i64 = 0;
/// format_year_month の書式: 令和8年12月
pub const YM_WAREKI: i64 = 1;
/// format_year_month の書式: R8.12
pub const YM_ABBR: i64 = 2;
/// format_year_month の書式: R08.12
pub const YM_ABBR_ZERO: i64 = 3;

const KPOS: &str = "〇一二三四五六七八九";
const KALL: &str = "〇一二三四五六七八九十百千";
/// これより大きい元号の年は、通日を計算せずに判定する
const BIG_YR: i64 = 10_000_000;

fn is_ws(c: char) -> bool {
    matches!(c, ' ' | '\t' | '\r' | '\n' | '　')
}

fn is_digit(c: char) -> bool {
    c.is_ascii_digit()
}

fn in_kall(c: char) -> bool {
    KALL.contains(c)
}

fn kpos_index(c: char) -> Option<i64> {
    KPOS.chars().position(|x| x == c).map(|i| i as i64)
}

fn norm(text: &str) -> Vec<char> {
    text.chars()
        .map(|c| {
            let o = c as u32;
            if (0xFF01..=0xFF5E).contains(&o) {
                char::from_u32(o - 0xFEE0).unwrap_or(c)
            } else {
                c
            }
        })
        .collect()
}

fn strip_ws(s: &[char]) -> &[char] {
    let mut i = 0;
    let mut j = s.len();
    while i < j && is_ws(s[i]) {
        i += 1;
    }
    while j > i && is_ws(s[j - 1]) {
        j -= 1;
    }
    &s[i..j]
}

fn all_digits(s: &[char]) -> bool {
    // 呼び出し側は長さ 8・6 を確かめてから呼ぶので、空は来ない
    s.iter().all(|c| is_digit(*c))
}

fn atoi(s: &[char]) -> i64 {
    let mut n: i64 = 0;
    for c in s {
        n = (n * 10 + i64::from(*c as u8 - b'0')).min(1_000_000_000_000_000);
    }
    n
}

fn starts_at(s: &[char], i: usize, p: &str) -> bool {
    let pc: Vec<char> = p.chars().collect();
    // i は常に s の長さ以下（呼び出し側は i < 長さ か 0）
    s[i..].starts_with(&pc)
}

/// 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば None
fn weekday_token(tok: &[char]) -> Option<i64> {
    let kanji: Vec<char> = WD_KANJI.iter().map(|s| s.chars().next().unwrap_or(' ')).collect();
    if tok.len() == 1 {
        if let Some(i) = kanji.iter().position(|c| *c == tok[0]) {
            return Some(i as i64 + 1);
        }
    }
    if tok.len() == 3 && tok[1] == '曜' && tok[2] == '日' {
        if let Some(i) = kanji.iter().position(|c| *c == tok[0]) {
            return Some(i as i64 + 1);
        }
    }
    let low: String = tok.iter().map(|c| c.to_ascii_lowercase()).collect();
    (0..7).find(|&i| low == WD_EN3[i].to_ascii_lowercase() || low == WD_EN[i].to_ascii_lowercase()).map(|i| i as i64 + 1)
}

/// 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
fn squeeze_ws(s: &[char]) -> R<Vec<char>> {
    let mut out = Vec::with_capacity(s.len());
    for (i, &c) in s.iter().enumerate() {
        if is_ws(c) {
            // 呼び出し側が前後の空白を strip_ws で取り除いてあるので、空白の前にも後ろにも必ず文字がある（i >= 1・空白の列の後ろに非空白）。
            // 後ろの文字が見つからないとき（来ない）は c（空白）を当てて、数字と見なさない
            let next = s[i + 1..].iter().copied().find(|x| !is_ws(*x)).unwrap_or(c);
            if (is_digit(s[i - 1]) || in_kall(s[i - 1])) && (is_digit(next) || in_kall(next)) {
                return Err(parse_error("読み取れません").with_code(ec::UNREADABLE));
            }
            continue;
        }
        out.push(c);
    }
    Ok(out)
}

/// 末尾の曜日を取り除く。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、かっこなしの `月曜日` だけ
fn strip_weekday(s: &[char]) -> (Vec<char>, Option<i64>) {
    let n = s.len();
    if n > 0 && s[n - 1] == ')' {
        if let Some(i) = s.iter().rposition(|c| *c == '(') {
            if let Some(w) = weekday_token(&s[i + 1..n - 1]) {
                return (strip_ws(&s[..i]).to_vec(), Some(w));
            }
        }
    }
    if n >= 3 && s[n - 2] == '曜' && s[n - 1] == '日' {
        for (i, k) in WD_KANJI.iter().enumerate() {
            if k.starts_with(s[n - 3]) {
                return (strip_ws(&s[..n - 3]).to_vec(), Some(i as i64 + 1));
            }
        }
    }
    (s.to_vec(), None)
}

#[derive(Clone, Copy)]
struct Form {
    /// 'a' 半角・'p' 漢数字の並べ書き・'l' 漢数字の位取り
    kind: u8,
    /// 半角と並べ書きは桁数
    n: i64,
    /// 位取りで千があるか
    has_sen: bool,
}

struct Num {
    /// 'a' か 'k'
    kind: u8,
    val: i64,
    /// 値を 400 で割った余り（値が上限で丸められても、うるう年の判定ができるように）
    mod400: i64,
    form: Form,
    next: usize,
}

fn kanji_value(tok: &[char]) -> Option<(i64, i64, Form)> {
    if tok.iter().all(|c| kpos_index(*c).is_some()) {
        let (mut v, mut m): (i64, i64) = (0, 0);
        for c in tok {
            let k = kpos_index(*c).unwrap_or(0);
            v = (v * 10 + k).min(1_000_000_000_000_000);
            m = (m * 10 + k) % 400;
        }
        return Some((v, m, Form { kind: b'p', n: tok.len() as i64, has_sen: false }));
    }
    let (mut pos, mut total, mut has_sen) = (0usize, 0i64, false);
    for (unit, mult) in [('千', 1000i64), ('百', 100), ('十', 10)] {
        if pos + 1 < tok.len() && kpos_index(tok[pos]).is_some_and(|k| k >= 1) && tok[pos + 1] == unit {
            total += kpos_index(tok[pos]).unwrap_or(0) * mult;
            pos += 2;
            has_sen = has_sen || unit == '千';
        } else if pos < tok.len() && tok[pos] == unit {
            total += mult;
            pos += 1;
            has_sen = has_sen || unit == '千';
        }
    }
    if pos < tok.len() && kpos_index(tok[pos]).is_some_and(|k| k >= 1) {
        total += kpos_index(tok[pos]).unwrap_or(0);
        pos += 1;
    }
    if pos != tok.len() {
        return None;
    }
    Some((total, total % 400, Form { kind: b'l', n: 0, has_sen }))
}

/// 数を読む。数でなければ None。漢数字の文法違反は PARSE
fn read_num(s: &[char], i: usize) -> R<Option<Num>> {
    if i >= s.len() {
        return Ok(None);
    }
    let c = s[i];
    if is_digit(c) {
        let mut j = i;
        while j < s.len() && is_digit(s[j]) {
            j += 1;
        }
        return Ok(Some(Num {
            kind: b'a',
            val: atoi(&s[i..j]),
            mod400: s[i..j].iter().fold(0, |m, c| (m * 10 + i64::from(*c as u8 - b'0')) % 400),
            form: Form { kind: b'a', n: (j - i) as i64, has_sen: false },
            next: j,
        }));
    }
    if in_kall(c) {
        let mut j = i;
        while j < s.len() && in_kall(s[j]) {
            j += 1;
        }
        return match kanji_value(&s[i..j]) {
            Some((v, m, f)) => Ok(Some(Num { kind: b'k', val: v, mod400: m, form: f, next: j })),
            None => Err(parse_error("読み取れません").with_code(ec::UNREADABLE)),
        };
    }
    Ok(None)
}

/// 元号の書き出し。(元号の番号, 読んだ長さ)。無ければ None
fn read_era_prefix(s: &[char]) -> Option<(usize, usize)> {
    for (i, e) in ERAS.iter().enumerate() {
        if starts_at(s, 0, e.name) {
            return Some((i, 2));
        }
    }
    for (i, e) in ERAS.iter().enumerate() {
        if starts_at(s, 0, e.short) {
            return Some((i, 1));
        }
    }
    let c0 = s.first().copied().unwrap_or(' ');
    if c0.is_ascii_alphabetic() {
        let u = c0.to_ascii_uppercase().to_string();
        for (i, e) in ERAS.iter().enumerate() {
            if u == e.abbr {
                return Some((i, 1));
            }
        }
    }
    None
}

/// 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
fn greg_year_ok(t: &Num) -> bool {
    if t.kind == b'a' {
        return t.form.n == 4;
    }
    (t.form.kind == b'p' && t.form.n == 4) || (t.form.kind == b'l' && t.form.has_sen)
}

fn perr() -> DateError {
    parse_error("読み取れません").with_code(ec::UNREADABLE)
}

/// 書き方を読んだだけの結果（意味の検査はしない）。元号の番号（西暦は None）・年・月・日（年月のときは -1）
struct Scanned {
    era: Option<usize>,
    year: i64,
    /// 年の値を 400 で割った余り（年が上限で丸められたときのうるう年の判定用）
    year_mod: i64,
    month: i64,
    day: i64,
}

fn scan(s: &[char], with_day: bool) -> R<Scanned> {
    if with_day && s.len() == 8 && all_digits(s) {
        return Ok(Scanned { era: None, year: atoi(&s[..4]), year_mod: 0, month: atoi(&s[4..6]), day: atoi(&s[6..]) });
    }
    if !with_day && s.len() == 6 && all_digits(s) {
        return Ok(Scanned { era: None, year: atoi(&s[..4]), year_mod: 0, month: atoi(&s[4..]), day: -1 });
    }
    let era_k = read_era_prefix(s);
    let mut i = era_k.map_or(0, |e| e.1);
    let mut gan = false;
    let (ykind, yv, ymod);
    if era_k.is_some() {
        if i < s.len() && s[i] == '元' {
            gan = true;
            yv = 1;
            ymod = 1;
            ykind = b'g';
            i += 1;
        } else {
            let t = read_num(s, i)?.ok_or_else(perr)?;
            if t.kind == b'a' && t.form.n > 3 {
                return Err(perr());
            }
            ykind = t.kind;
            yv = t.val;
            ymod = t.mod400;
            i = t.next;
        }
    } else {
        let t = read_num(s, i)?.ok_or_else(perr)?;
        if !greg_year_ok(&t) {
            return Err(perr());
        }
        ykind = t.kind;
        yv = t.val;
        ymod = t.mod400;
        i = t.next;
    }
    if i >= s.len() {
        return Err(perr());
    }
    let sep = s[i];
    let marker = if sep == '年' {
        true
    } else if matches!(sep, '.' | '/' | '-') && !gan && ykind == b'a' {
        false // 記号の区切りは半角の数だけ
    } else {
        return Err(perr());
    };
    i += 1;
    let t = read_num(s, i)?.ok_or_else(perr)?;
    if (t.kind == b'a' && t.form.n > 2) || (!marker && t.kind != b'a') {
        return Err(perr());
    }
    let mv = t.val;
    i = t.next;
    let mut dv = -1;
    if marker {
        if i >= s.len() || s[i] != '月' {
            return Err(perr());
        }
        i += 1;
        if with_day {
            let t = read_num(s, i)?.ok_or_else(perr)?;
            if t.kind == b'a' && t.form.n > 2 {
                return Err(perr());
            }
            dv = t.val;
            i = t.next;
            if i >= s.len() || s[i] != '日' {
                return Err(perr());
            }
            i += 1;
        }
    } else if with_day {
        if i >= s.len() || s[i] != sep {
            return Err(perr());
        }
        let t = read_num(s, i + 1)?.ok_or_else(perr)?;
        if t.kind != b'a' || t.form.n > 2 {
            return Err(perr());
        }
        dv = t.val;
        i = t.next;
    }
    if i != s.len() {
        return Err(perr());
    }
    Ok(Scanned { era: era_k.map(|e| e.0), year: yv, year_mod: ymod, month: mv, day: dv })
}

fn resolve_date(sc: &Scanned) -> R<i64> {
    let (yv, m, d) = (sc.year, sc.month, sc.day);
    let ei = match sc.era {
        None => {
            if !(1..=12).contains(&m) || d < 1 || d > dim(yv, m) {
                return Err(invalid("不正な値です").with_code(com::NO_SUCH_DATE));
            }
            if !(1..=9999).contains(&yv) {
                return Err(range_error_code("日付が範囲外です", dec::YEAR_OUT_OF_RANGE));
            }
            return Ok(to_ord(yv, m, d));
        }
        Some(i) => i,
    };
    let e = &ERAS[ei];
    if yv < 1 {
        return Err(invalid("不正な値です").with_code(dec::BAD_ERA_YEAR));
    }
    // 年が丸められているほど大きいときは、うるう年の判定を 400 で割った余りで行う
    let gy = if yv > BIG_YR { 400 + (from_ord(e.start).0 + sc.year_mod - 1) % 400 } else { from_ord(e.start).0 + yv - 1 };
    if !(1..=12).contains(&m) || d < 1 || d > dim(gy, m) {
        return Err(invalid("不正な値です").with_code(com::NO_SUCH_DATE));
    }
    if yv > BIG_YR {
        // はるか先の年: 通日を計算するまでもなく、元号の末日より後（または和暦の範囲より後）
        return Err(if e.end.is_some() { invalid("不正な値です").with_code(dec::OUTSIDE_ERA) } else { range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE) });
    }
    let n = to_ord(gy, m, d);
    if n < WAREKI_MIN_ORD {
        return Err(range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE));
    }
    if n < e.start || e.end.is_some_and(|end| n > end) {
        return Err(invalid("不正な値です").with_code(dec::OUTSIDE_ERA));
    }
    if n > WAREKI_MAX_ORD {
        return Err(range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE));
    }
    Ok(n)
}

fn parse_date_ord(text: &str) -> R<i64> {
    let s0 = norm(text);
    let s1 = strip_ws(&s0);
    let (s2, wd) = strip_weekday(s1);
    if s2.is_empty() {
        return Err(perr());
    }
    let s = squeeze_ws(&s2)?;
    let sc = scan(&s, true)?;
    let n = resolve_date(&sc)?;
    if let Some(w) = wd {
        if iso_wd(n) != w {
            return Err(invalid("不正な値です").with_code(ec::WEEKDAY_MISMATCH)); // 曜日が日付と合わない
        }
    }
    Ok(n)
}

fn fmt_era_year(ey: i64) -> String {
    if ey == 1 {
        "元".to_string()
    } else {
        ey.to_string()
    }
}

/// 書式の記号（長い順）
const TOKENS: [&str; 16] = [
    "yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee", "m", "d", "g", "e", "E",
];

fn format_date_ord(n: i64, pattern: &str) -> R<String> {
    let (y, m, d) = from_ord(n);
    let wd = (iso_wd(n) - 1) as usize;
    let p: Vec<char> = pattern.chars().collect();
    let mut out = String::new();
    let mut i = 0;
    while i < p.len() {
        let c = p[i];
        if c == '"' {
            match p[i + 1..].iter().position(|x| *x == '"') {
                None => return Err(invalid("不正な値です").with_code(ec::UNCLOSED_QUOTE)), // 決め: 閉じていない引用符は INVALID
                Some(k) => {
                    out.extend(p[i + 1..i + 1 + k].iter());
                    i += k + 2;
                }
            }
            continue;
        }
        let tok = TOKENS.iter().find(|t| starts_at(&p, i, t));
        let tok = match tok {
            None => {
                out.push(c);
                i += 1;
                continue;
            }
            Some(t) => *t,
        };
        i += tok.len();
        match tok {
            "yyyy" => out.push_str(&format!("{:04}", y)),
            "yy" => out.push_str(&format!("{:02}", y % 100)),
            "m" => out.push_str(&m.to_string()),
            "mm" => out.push_str(&format!("{:02}", m)),
            "d" => out.push_str(&d.to_string()),
            "dd" => out.push_str(&format!("{:02}", d)),
            "dddd" => out.push_str(WD_EN[wd]),
            "ddd" => out.push_str(WD_EN3[wd]),
            "aaaa" => {
                out.push_str(WD_KANJI[wd]);
                out.push_str("曜日");
            }
            "aaa" => out.push_str(WD_KANJI[wd]),
            _ => {
                let (ei, ey) = era_parts(n)?;
                let e = &ERAS[ei];
                match tok {
                    "ggg" => out.push_str(e.name),
                    "gg" => out.push_str(e.short),
                    "g" => out.push_str(e.abbr),
                    "e" => out.push_str(&ey.to_string()),
                    "ee" => out.push_str(&format!("{:02}", ey)),
                    _ => out.push_str(&fmt_era_year(ey)),
                }
            }
        }
    }
    Ok(out)
}

fn format_range_ord(a: i64, b: i64, style: i64) -> R<String> {
    if !(0..=3).contains(&style) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    if a > b {
        return Err(invalid("不正な値です").with_code(cec::END_BEFORE_START));
    }
    if style <= 1 {
        let (ay, am, ad) = from_ord(a);
        let (by, bm, bd) = from_ord(b);
        let left = format!("{}年{}月{}日", ay, am, ad);
        if style == 1 && a == b {
            return Ok(left);
        }
        let right = if style == 0 || ay != by {
            format!("{}年{}月{}日", by, bm, bd)
        } else if am != bm {
            format!("{}月{}日", bm, bd)
        } else {
            format!("{}日", bd)
        };
        return Ok(format!("{}〜{}", left, right));
    }
    let (ea, eya) = era_parts(a)?;
    let (eb, eyb) = era_parts(b)?;
    let (_, am, ad) = from_ord(a);
    let (_, bm, bd) = from_ord(b);
    let left = format!("{}{}年{}月{}日", ERAS[ea].name, fmt_era_year(eya), am, ad);
    if style == 3 && a == b {
        return Ok(left);
    }
    let right = if style == 2 || ea != eb || eya != eyb {
        format!("{}{}年{}月{}日", ERAS[eb].name, fmt_era_year(eyb), bm, bd)
    } else if am != bm {
        format!("{}月{}日", bm, bd)
    } else {
        format!("{}日", bd)
    };
    Ok(format!("{}〜{}", left, right))
}

fn parse_year_month_str(text: &str) -> R<String> {
    let s0 = norm(text);
    let s1 = strip_ws(&s0);
    let mut s = squeeze_ws(s1)?;
    if s.len() > 1 && matches!(s[s.len() - 1], '分' | '度') {
        s.pop(); // 決め: `分` `度` はどの書き方の後ろにもつけてよい
    }
    if s.is_empty() {
        return Err(perr());
    }
    let sc = scan(&s, false)?;
    let (yv, m) = (sc.year, sc.month);
    if !(1..=12).contains(&m) {
        return Err(invalid("不正な値です").with_code(cec::BAD_MONTH));
    }
    let ei = match sc.era {
        None => {
            if !(1..=9999).contains(&yv) {
                return Err(range_error_code("日付が範囲外です", dec::YEAR_OUT_OF_RANGE));
            }
            return Ok(fmt_ym(yv, m));
        }
        Some(i) => i,
    };
    if yv < 1 {
        return Err(invalid("不正な値です").with_code(dec::BAD_ERA_YEAR));
    }
    let e = &ERAS[ei];
    if yv > BIG_YR {
        return Err(if e.end.is_some() { invalid("不正な値です").with_code(dec::OUTSIDE_ERA) } else { range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE) });
    }
    let gy = from_ord(e.start).0 + yv - 1;
    let (first, last) = (to_ord(gy, m, 1), to_ord(gy, m, dim(gy, m)));
    if last < WAREKI_MIN_ORD {
        return Err(range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE));
    }
    if last < e.start || e.end.is_some_and(|end| first > end) {
        return Err(invalid("不正な値です").with_code(dec::OUTSIDE_ERA)); // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
    }
    if first > WAREKI_MAX_ORD {
        return Err(range_error_code("日付が範囲外です", dec::WAREKI_OUT_OF_RANGE));
    }
    Ok(fmt_ym(gy, m))
}

fn format_year_month_str(ym: &str, style: i64) -> R<String> {
    let (y, m) = parse_ym(ym)?;
    if style == 0 {
        return Ok(format!("{}年{}月", y, m));
    }
    if !(1..=3).contains(&style) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    let last = to_ord(y, m, dim(y, m)); // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
    let (ei, ey) = era_parts(last)?;
    let e = &ERAS[ei];
    Ok(match style {
        1 => format!("{}{}年{}月", e.name, fmt_era_year(ey), m),
        2 => format!("{}{}.{}", e.abbr, ey, m),
        _ => format!("{}{:02}.{:02}", e.abbr, ey, m),
    })
}

/// 西暦・和暦・漢数字・曜日つきの日付を読んで [`Date`] にする
pub fn parse_date(text: &str) -> R<Date> {
    parse_date_body(text).map_err(|e| e.look(crate::dates_text::error_codes::LOOK_TEXT_PARSE_DATE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_date_body(text: &str) -> R<Date> {
    date_of(parse_date_ord(text)?)
}

/// Excel の表示形式の日付の記号（`yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"`）で書く
pub fn format_date(date: Date, pattern: &str) -> R<String> {
    format_date_body(date, pattern)
        .map_err(|e| e.look(crate::dates_text::error_codes::LOOK_TEXT_FORMAT_DATE, &[&Lit("日付"), &pattern]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_date_body(date: Date, pattern: &str) -> R<String> {
    format_date_ord(ord_of(date), pattern)
}

/// 期間を文字にする。from が後なら INVALID。style は `RANGE_*` の定数
pub fn format_range(from_date: Date, to_date: Date, style: i64) -> R<String> {
    format_range_body(from_date, to_date, style)
        .map_err(|e| e.look(crate::dates_text::error_codes::LOOK_TEXT_FORMAT_RANGE, &[&Lit("日付"), &Lit("日付"), &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_range_body(from_date: Date, to_date: Date, style: i64) -> R<String> {
    format_range_ord(ord_of(from_date), ord_of(to_date), style)
}

/// 年月を読んで `YYYY-MM` にする
pub fn parse_year_month(text: &str) -> R<String> {
    parse_year_month_body(text)
        .map_err(|e| e.look(crate::dates_text::error_codes::LOOK_TEXT_PARSE_YEAR_MONTH, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_year_month_body(text: &str) -> R<String> {
    parse_year_month_str(text)
}

/// `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。style は `YM_*` の定数
pub fn format_year_month(ym: &str, style: i64) -> R<String> {
    format_year_month_body(ym, style)
        .map_err(|e| e.look(crate::dates_text::error_codes::LOOK_TEXT_FORMAT_YEAR_MONTH, &[&ym, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_year_month_body(ym: &str, style: i64) -> R<String> {
    format_year_month_str(ym, style)
}
