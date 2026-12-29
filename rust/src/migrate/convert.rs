//! 表の一括変換（`migrate.convert.*`）。

use crate::com_error_detail::Look;
use crate::migrate::error_codes as ec;
use super::value::{fit_decimal, fit_int, fit_text, pad_inner, set_scale_inner, split_part_inner, substr_inner};
use super::*;
use crate::dates_text;
use crate::nayose;
use crate::number;
use crate::text::{cp932, kana};

/// 変換の種類の引数 1 つの仕様。typ: "int"（下 lo・上 hi・既定 def_i）・"str"（既定 def_s・空を許すか）・"enum"（候補 cands・既定 def_s）
#[derive(Clone)]
struct PSpec {
    typ: &'static str,
    lo: i64,
    hi: i64,
    def_i: i64,
    def_s: &'static str,
    has_def: bool,
    allow_empty: bool,
    cands: &'static [&'static str],
}

fn p_i(lo: i64, hi: i64, d: Option<i64>) -> PSpec {
    PSpec {
        typ: "int",
        lo,
        hi,
        def_i: d.unwrap_or(0),
        def_s: "",
        has_def: d.is_some(),
        allow_empty: true,
        cands: &[],
    }
}

fn p_s(d: Option<&'static str>) -> PSpec {
    PSpec {
        typ: "str",
        lo: 0,
        hi: 0,
        def_i: 0,
        def_s: d.unwrap_or(""),
        has_def: d.is_some(),
        allow_empty: true,
        cands: &[],
    }
}

fn p_sn() -> PSpec {
    let mut p = p_s(None);
    p.allow_empty = false;
    p
}

fn p_e(cands: &'static [&'static str], d: &'static str) -> PSpec {
    PSpec {
        typ: "enum",
        lo: 0,
        hi: 0,
        def_i: 0,
        def_s: d,
        has_def: true,
        allow_empty: true,
        cands,
    }
}

/// 正規化した引数 1 つ
#[derive(Clone, Default)]
struct Pv {
    i: i64,
    s: String,
}

type KindFn = fn(&str, &[Pv]) -> Res<String>;

struct KindDef {
    spec: Vec<PSpec>,
    blank: bool, // 読み取りの種類か（空のゆれなら "" を返す）
    f: Option<KindFn>, // None は concat（apply だけ）
}

const KINDS: [&str; 38] = [
    "blank",
    "bool",
    "code_normalize",
    "concat",
    "const",
    "copy",
    "cp932_safe",
    "date",
    "date_format",
    "decimal",
    "default",
    "digits",
    "fit",
    "hankaku",
    "hira2kata",
    "int",
    "kanji",
    "kata2hira",
    "lower",
    "nayose_address",
    "nayose_company",
    "nayose_kana",
    "nayose_person",
    "nayose_text",
    "number",
    "pad",
    "phone",
    "postal",
    "replace",
    "scale",
    "split",
    "substr",
    "trim",
    "upper",
    "wareki",
    "wareki_format",
    "year_month",
    "zenkaku",
];

const UNITS: [&str; 3] = ["chars", "cp932", "utf8"];
const FIT_MODES: [&str; 2] = ["cut", "error"];

fn index_of(xs: &[&str], s: &str) -> i64 {
    xs.iter().position(|&x| x == s).map_or(-1, |i| i as i64)
}

fn parse_date_str(t: &str) -> Res<crate::dates::Date> {
    lib_date(dates_text::parse_date(strip(t)))
}

fn kind_def(kind: &str) -> Option<KindDef> {
    let k = |spec: Vec<PSpec>, blank: bool, f: Option<KindFn>| Some(KindDef { spec, blank, f });
    match kind {
        "copy" => k(vec![], false, Some(|t, _| Ok(t.to_string()))),
        "trim" => k(vec![], false, Some(|t, _| Ok(strip(t).to_string()))),
        "const" => k(vec![p_s(None)], false, Some(|_, p| Ok(p[0].s.clone()))),
        "default" => k(
            vec![p_s(None)],
            false,
            Some(|t, p| Ok(if is_blank(t) { p[0].s.clone() } else { t.to_string() })),
        ),
        "blank" => k(vec![], false, Some(|t, _| Ok(if is_blank(t) { String::new() } else { t.to_string() }))),
        "upper" => k(vec![], false, Some(|t, _| Ok(t.chars().map(|c| c.to_ascii_uppercase()).collect()))),
        "lower" => k(vec![], false, Some(|t, _| Ok(ascii_lower(t)))),
        "substr" => k(vec![p_i(1, MAX_LEN, None), p_i(0, MAX_LEN, None)], false, Some(|t, p| substr_inner(t, p[0].i, p[1].i))),
        "split" => k(vec![p_sn(), p_i(1, MAX_LEN, None)], false, Some(|t, p| split_part_inner(t, &p[0].s, p[1].i))),
        "pad" => k(
            vec![p_i(0, MAX_LEN, None), p_s(Some("0")), p_e(&["L", "R"], "L")],
            false,
            Some(|t, p| pad_inner(t, p[0].i, &p[1].s, if p[2].s == "L" { 0 } else { 1 })),
        ),
        "replace" => k(vec![p_sn(), p_s(None)], false, Some(|t, p| Ok(t.replace(&p[0].s, &p[1].s)))),
        "digits" => k(
            vec![],
            false,
            Some(|t, _| Ok(fullwidth_ascii_to_half(t).chars().filter(|c| c.is_ascii_digit()).collect())),
        ),
        "fit" => k(
            vec![p_i(1, MAX_LEN, None), p_e(&UNITS, "chars"), p_e(&FIT_MODES, "cut")],
            false,
            Some(|t, p| fit_text(t, p[0].i, index_of(&UNITS, &p[1].s), index_of(&FIT_MODES, &p[2].s))),
        ),
        "bool" => k(
            vec![p_s(Some("true")), p_s(Some("false"))],
            true,
            Some(|t, p| Ok(if parse_bool(t)? == Some(true) { p[0].s.clone() } else { p[1].s.clone() })),
        ),
        "number" => k(
            vec![p_i(0, 2, Some(0))],
            true,
            Some(|t, p| {
                let d = read_number(t, p[0].i)?;
                Ok(fmt_dec(&d.v, d.s))
            }),
        ),
        "scale" => k(vec![p_i(0, 18, None), p_i(0, 3, Some(1))], true, Some(|t, p| set_scale_inner(t, p[0].i, p[1].i))),
        "decimal" => k(
            vec![p_i(1, 38, None), p_i(0, 38, None), p_i(0, 3, Some(1))],
            true,
            Some(|t, p| fit_decimal(t, p[0].i, p[1].i, p[2].i)),
        ),
        "int" => k(
            vec![p_e(&["8", "16", "32", "64"], "64"), p_e(&["0", "1"], "1")],
            true,
            Some(|t, p| fit_int(t, p[0].s.parse().unwrap_or(0), p[1].s == "1")),
        ),
        "date" => k(vec![], true, Some(|t, _| Ok(parse_date_str(t)?.to_string()))),
        "wareki" => k(vec![], true, Some(|t, _| Ok(lib_date(crate::dates::parse(strip(t)))?.to_string()))),
        "date_format" => k(
            vec![p_sn()],
            true,
            Some(|t, p| lib_date(dates_text::format_date(parse_date_str(t)?, &p[0].s))),
        ),
        "year_month" => k(vec![], true, Some(|t, _| lib_date(dates_text::parse_year_month(strip(t))))),
        "wareki_format" => k(
            vec![p_i(0, 3, Some(0))],
            true,
            Some(|t, p| {
                let d = parse_date_str(t)?;
                let style = match p[0].i {
                    0 => crate::dates::Style::Kanji,
                    1 => crate::dates::Style::KanjiNum,
                    2 => crate::dates::Style::Alpha,
                    _ => crate::dates::Style::AlphaPad,
                };
                lib_date(crate::dates::format_style(d, style))
            }),
        ),
        "hankaku" => k(vec![p_i(0, 15, Some(15))], false, Some(|t, p| Ok(kana::to_hankaku(t, p[0].i as u32)))),
        "zenkaku" => k(vec![p_i(0, 15, Some(15))], false, Some(|t, p| Ok(kana::to_zenkaku(t, p[0].i as u32)))),
        "hira2kata" => k(vec![], false, Some(|t, _| Ok(kana::hiragana_to_katakana(t)))),
        "kata2hira" => k(vec![], false, Some(|t, _| Ok(kana::katakana_to_hiragana(t)))),
        "nayose_text" => k(vec![p_i(0, 255, Some(63))], false, Some(|t, p| lib(nayose::normalize_text(t, p[0].i as i32)))),
        "nayose_company" => k(
            vec![p_i(0, 255, Some(63)), p_i(0, 2, Some(0))],
            false,
            Some(|t, p| lib(nayose::normalize_company(t, p[0].i as i32, p[1].i as i32))),
        ),
        "nayose_person" => k(vec![p_i(0, 255, Some(63))], false, Some(|t, p| lib(nayose::normalize_person(t, p[0].i as i32)))),
        "nayose_kana" => k(vec![p_i(0, 255, Some(63))], false, Some(|t, p| lib(nayose::normalize_kana(t, p[0].i as i32)))),
        "nayose_address" => k(vec![p_i(0, 255, Some(63))], false, Some(|t, p| lib(nayose::normalize_address(t, p[0].i as i32)))),
        "kanji" => k(vec![], false, Some(|t, _| Ok(nayose::standard_kanji(t)))),
        "phone" => k(vec![], true, Some(|t, _| lib(number::phone::format_phone(strip(t))))),
        "postal" => k(vec![], true, Some(|t, _| lib(number::phone::format_postal_code(strip(t))))),
        "cp932_safe" => k(vec![], false, Some(|t, _| Ok(cp932::to_cp932_safe(t)))),
        "code_normalize" => k(vec![], false, Some(|t, _| Ok(number::check_digits::normalize(t)))),
        "concat" => k(vec![p_s(Some(""))], false, None), // 複数の元の列をつなぐ（apply だけ）
        _ => None,
    }
}

/// 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID
fn norm_params(kind: &str, params: &[String]) -> Res<Vec<Pv>> {
    let kd = kind_def(kind).ok_or_else(|| invalid("不正な値です").with_code(ec::BAD_PARAM))?;
    if params.len() > kd.spec.len() {
        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
    }
    let mut out: Vec<Pv> = Vec::with_capacity(kd.spec.len());
    for (i, sp) in kd.spec.iter().enumerate() {
        if i < params.len() {
            let p = &params[i];
            match sp.typ {
                "int" => {
                    if !is_dig(p) || p.len() > 9 {
                        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
                    }
                    let n = atoi(p);
                    if n < sp.lo || n > sp.hi {
                        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
                    }
                    out.push(Pv { i: n, s: String::new() });
                }
                "enum" => {
                    if !sp.cands.contains(&p.as_str()) {
                        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
                    }
                    out.push(Pv { i: 0, s: p.clone() });
                }
                _ => {
                    if p.is_empty() && !sp.allow_empty {
                        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
                    }
                    out.push(Pv { i: 0, s: p.clone() });
                }
            }
        } else {
            if !sp.has_def {
                return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
            }
            if sp.typ == "int" {
                out.push(Pv { i: sp.def_i, s: String::new() });
            } else {
                out.push(Pv { i: 0, s: sp.def_s.to_string() });
            }
        }
    }
    if kind == "decimal" && out[1].i > out[0].i {
        return Err(invalid("不正な値です").with_code(ec::BAD_PARAM));
    }
    Ok(out)
}

fn convert_value(text: &str, kind: &str, params: &[String]) -> Res<String> {
    let p = norm_params(kind, params)?;
    let kd = kind_def(kind).ok_or_else(|| invalid("不正な値です").with_code(ec::BAD_PARAM))?;
    let f = kd.f.ok_or_else(|| invalid("不正な値です").with_code(ec::CONCAT_NEEDS_TABLE))?;
    if kd.blank && is_blank(text) {
        return Ok(String::new());
    }
    surrogate_free(text)?;
    f(text, &p)
}

struct Rule {
    name: String,
    srcs: Vec<i64>,
    kind: String,
    params: Vec<Pv>,
}

/// 定義の表 `新しい列の名前|元の列|種類|引数…` を検査する
fn prep_defs(defs: &[Vec<String>], ncols: usize) -> Res<Vec<Rule>> {
    if defs.len() as i64 > MAX_COLS {
        return Err(range().with_code(ec::TOO_MANY_RULES));
    }
    if defs.is_empty() {
        return Err(invalid_w("defs:0", "").with_code(ec::EMPTY_DEFS));
    }
    let mut rules = Vec::with_capacity(defs.len());
    for (idx, r) in defs.iter().enumerate() {
        let w = format!("defs:{}", idx + 1);
        let bad = |c: &'static str| invalid_w(&w, "").with_code(c);
        if r.len() < 3 {
            return Err(bad(ec::BAD_DEF_ROW));
        }
        let (name, src, kind) = (&r[0], &r[1], &r[2]);
        if kind_def(kind).is_none() {
            return Err(bad(ec::BAD_DEF_ROW));
        }
        let mut srcs: Vec<i64> = Vec::new();
        if src == "0" {
            if kind != "const" {
                return Err(bad(ec::BAD_DEF_ROW));
            }
        } else {
            let parts: Vec<&str> = src.split('+').collect();
            if parts.len() > 1 && kind != "concat" {
                return Err(bad(ec::BAD_DEF_ROW));
            }
            for p in &parts {
                if !is_dig(p) || p.len() > 4 || p.starts_with('0') || atoi(p) > MAX_COLS {
                    return Err(bad(ec::BAD_DEF_SOURCE));
                }
                if ncols > 0 && atoi(p) > ncols as i64 {
                    return Err(bad(ec::BAD_DEF_SOURCE));
                }
                srcs.push(atoi(p));
            }
            if parts.len() as i64 > MAX_LEN {
                return Err(bad(ec::BAD_DEF_SOURCE));
            }
        }
        let params = norm_params(kind, &r[3..]).map_err(|e| invalid_w(&w, "").inherit(&e))?;
        rules.push(Rule { name: name.clone(), srcs, kind: kind.clone(), params });
    }
    Ok(rules)
}

fn apply_rule(row: &[String], r: &Rule) -> Res<String> {
    if r.kind == "concat" {
        for &c in &r.srcs {
            surrogate_free(cell(row, c))?;
        }
        let parts: Vec<&str> = r.srcs.iter().map(|&c| cell(row, c)).collect();
        return Ok(parts.join(&r.params[0].s));
    }
    let t = if r.srcs.is_empty() { "" } else { cell(row, r.srcs[0]) };
    let kd = kind_def(&r.kind).ok_or_else(|| invalid("不正な値です").with_code(ec::BAD_PARAM))?;
    if kd.blank && is_blank(t) {
        return Ok(String::new());
    }
    surrogate_free(t)?;
    // f が無いのは concat だけで、上で処理済み
    kd.f.map_or(Ok(String::new()), |f| f(t, &r.params))
}

fn convert_table(
    table: &[Vec<String>],
    rules: &[Rule],
    header: bool,
    on_error: i64,
    mut errs: Option<&mut Vec<Vec<String>>>,
) -> Res<Vec<Vec<String>>> {
    check_table(table)?;
    let mut out: Vec<Vec<String>> = Vec::new();
    if header && !table.is_empty() {
        out.push(rules.iter().map(|r| r.name.clone()).collect());
    }
    for (idx, row) in table.iter().enumerate() {
        let ri = idx + 1;
        if header && ri == 1 {
            continue;
        }
        let mut nw: Vec<String> = Vec::new();
        for (ki, r) in rules.iter().enumerate() {
            let k = ki + 1;
            match apply_rule(row, r) {
                Ok(v) => nw.push(v),
                Err(e) => {
                    // 元の列が無い（srcs が空）のは const だけで、const は誤りにならない。空のときは "" にして、どちらの道も同じ答えになる
                    let src = r.srcs.first().map_or("", |&c| cell(row, c));
                    if let Some(es) = errs.as_deref_mut() {
                        es.push(vec![ri.to_string(), k.to_string(), r.name.clone(), code_of(&e), src.to_string()]);
                    }
                    if errs.is_none() && on_error == 0 {
                        return Err(at(&e, &format!("{}:{}", ri, k)));
                    }
                    if on_error == 2 {
                        nw.push(src.to_string());
                    } else {
                        nw.push(String::new());
                    }
                }
            }
        }
        out.push(nw);
    }
    Ok(out)
}

fn conv_opts(options: &str) -> Res<(bool, i64)> {
    let o = parse_opts(options, &["header", "on_error"], &[])?;
    Ok((opt_int(&o, "header", 0, 1, Some(0))? == 1, opt_int(&o, "on_error", 0, 2, Some(0))?))
}

// ---- 桁あふれ・文字数あふれの検出

struct Limit {
    col: i64,
    kind: String,
    a: Vec<i64>,
}

fn limit_arity(kind: &str) -> Option<usize> {
    match kind {
        "chars" | "cp932" | "utf8" => Some(1),
        "decimal" | "int" => Some(2),
        _ => None,
    }
}

fn prep_limits(limits: &[Vec<String>]) -> Res<Vec<Limit>> {
    if limits.len() as i64 > MAX_COLS {
        return Err(range().with_code(ec::TOO_MANY_RULES));
    }
    let mut out = Vec::with_capacity(limits.len());
    for (idx, r) in limits.iter().enumerate() {
        let w = format!("limits:{}", idx + 1);
        let bad = || invalid_w(&w, "").with_code(ec::BAD_LIMIT_ROW);
        if r.len() < 3 || !is_dig(&r[0]) || r[0].len() > 4 || r[0].starts_with('0') || atoi(&r[0]) > MAX_COLS {
            return Err(bad());
        }
        let k = &r[1];
        let n = limit_arity(k).ok_or_else(bad)?;
        if r.len() != 2 + n {
            return Err(bad());
        }
        if r[2..].iter().any(|x| !is_dig(x) || x.len() > 9) {
            return Err(bad());
        }
        let a: Vec<i64> = r[2..].iter().map(|x| atoi(x)).collect();
        match k.as_str() {
            "chars" | "cp932" | "utf8" => {
                if a[0] < 1 || a[0] > MAX_LEN {
                    return Err(bad());
                }
            }
            "decimal" => {
                // a[1] は数字だけの文字列を読んだ値なので 0 以上（検査は要らない）
                if !(a[0] >= 1 && a[0] <= 38 && a[1] <= a[0]) {
                    return Err(bad());
                }
            }
            _ => {
                if !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1)) {
                    return Err(bad());
                }
            }
        }
        out.push(Limit { col: atoi(&r[0]), kind: k.clone(), a });
    }
    Ok(out)
}

/// 値を 1 つ、名前で選んだ変換にかける
pub fn value(text: &str, kind: &str, params: &[String]) -> Res<String> {
    value_body(text, kind, params)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_VALUE, &[&text, &kind, &params]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn value_body(text: &str, kind: &str, params: &[String]) -> Res<String> {
    convert_value(text, kind, params)
}

/// 変換の種類の一覧（名前の昇順）
pub fn kinds() -> Res<Vec<String>> {
    let mut v: Vec<String> = KINDS.iter().map(|k| k.to_string()).collect();
    v.sort();
    Ok(v)
}

/// 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する
pub fn apply(table: &[Vec<String>], defs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    apply_body(table, defs, options)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_APPLY, &[&table, &defs, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_body(table: &[Vec<String>], defs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let (header, on_error) = conv_opts(options)?;
    let rules = prep_defs(defs, width(table))?;
    convert_table(table, &rules, header, on_error, None)
}

/// 変換の定義の誤りを調べる
pub fn check_defs(defs: &[Vec<String>], ncols: i64) -> Res<i64> {
    check_defs_body(defs, ncols)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_CHECK_DEFS, &[&defs, &ncols]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_defs_body(defs: &[Vec<String>], ncols: i64) -> Res<i64> {
    if ncols < 0 {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    Ok(prep_defs(defs, ncols as usize)?.len() as i64)
}

/// 変換で誤りになったセルの一覧（移行の報告書の材料）
pub fn errors(table: &[Vec<String>], defs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    errors_body(table, defs, options)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_ERRORS, &[&table, &defs, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn errors_body(table: &[Vec<String>], defs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let (header, _) = conv_opts(options)?;
    let rules = prep_defs(defs, width(table))?;
    let mut errs: Vec<Vec<String>> = Vec::new();
    convert_table(table, &rules, header, 1, Some(&mut errs))?;
    Ok(errs)
}

/// 表の 1 列だけを変換する
pub fn apply_column(table: &[Vec<String>], col: i64, kind: &str, params: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    apply_column_body(table, col, kind, params, options)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_APPLY_COLUMN, &[&table, &col, &kind, &params, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_column_body(table: &[Vec<String>], col: i64, kind: &str, params: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    let (header, on_error) = conv_opts(options)?;
    need_col(col)?;
    norm_params(kind, params)?;
    if kind_def(kind).and_then(|k| k.f).is_none() {
        return Err(invalid("不正な値です").with_code(ec::CONCAT_NEEDS_TABLE));
    }
    check_table(table)?;
    let mut out = Vec::with_capacity(table.len());
    for (idx, src) in table.iter().enumerate() {
        let ri = idx + 1;
        let mut row = src.clone();
        if !(header && ri == 1) {
            let t = cell(&row, col).to_string();
            let v = match convert_value(&t, kind, params) {
                Ok(v) => v,
                Err(e) => {
                    if on_error == 0 {
                        return Err(at(&e, &format!("{}:{}", ri, col)));
                    }
                    if on_error == 2 {
                        t
                    } else {
                        String::new()
                    }
                }
            };
            while (row.len() as i64) < col {
                row.push(String::new());
            }
            row[col as usize - 1] = v;
        }
        out.push(row);
    }
    Ok(out)
}

/// 桁あふれ・文字数あふれのセルを探す
pub fn find_overflow(table: &[Vec<String>], limits: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    find_overflow_body(table, limits, options)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_CONVERT_FIND_OVERFLOW, &[&table, &limits, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_overflow_body(table: &[Vec<String>], limits: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(options, &["header"], &[])?;
    let header = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let lim = prep_limits(limits)?;
    check_table(table)?;
    let mut out: Vec<Vec<String>> = Vec::new();
    for (idx, row) in table.iter().enumerate() {
        let ri = idx + 1;
        if header && ri == 1 {
            continue;
        }
        for l in &lim {
            let t = cell(row, l.col);
            let k = l.kind.as_str();
            if is_blank(t) && (k == "decimal" || k == "int") {
                continue;
            }
            // ここで空なのは chars・cp932・utf8 だけ（decimal・int の空は上で読み飛ばし済み）
            if t.is_empty() {
                continue;
            }
            let (rs, cs) = (ri.to_string(), l.col.to_string());
            match k {
                "chars" | "cp932" | "utf8" => {
                    let unit = index_of(&UNITS, k);
                    match text_length(t, unit) {
                        Err(_) => {
                            out.push(vec![rs, cs, k.to_string(), "-".to_string(), l.a[0].to_string()]);
                        }
                        Ok(n) => {
                            if n as i64 > l.a[0] {
                                out.push(vec![rs, cs, k.to_string(), n.to_string(), l.a[0].to_string()]);
                            }
                        }
                    }
                }
                "decimal" => {
                    if fit_decimal(t, l.a[0], l.a[1], 0).is_err() {
                        out.push(vec![rs, cs, k.to_string(), t.to_string(), format!("{},{}", l.a[0], l.a[1])]);
                    }
                }
                _ => {
                    if fit_int(t, l.a[0], l.a[1] == 1).is_err() {
                        let p = if l.a[1] == 1 { "s" } else { "u" };
                        out.push(vec![rs, cs, k.to_string(), t.to_string(), format!("{}{}", p, l.a[0])]);
                    }
                }
            }
        }
    }
    Ok(out)
}
