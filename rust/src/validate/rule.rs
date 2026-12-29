//! 列ごとの検査の規則（`validate.rule.*`）。

use crate::com_error_detail::Look;
use super::value::*;
use crate::validate::error_codes as ec;
use super::{reason, REASON_CODES};
use crate::bizcore::{invalid, invalid_w, range, Big, Res};
use crate::dates_text;
use crate::migrate::{atoi, dec_cmp, is_dig, parse_bool, read_number, strip, text_length, Dec, MAX_COLS, MAX_LEN};
use crate::number;
use std::collections::BTreeMap;

/// 検査の種類の引数 1 つ（整数・文字列・小数のどれか）
#[derive(Clone)]
pub(super) struct RParam {
    pub i: i64,
    pub s: String,
    pub d: Dec,
}

impl RParam {
    fn int(i: i64) -> RParam {
        RParam { i, s: String::new(), d: Dec { v: Big::zero(), s: 0 } }
    }

    fn string(s: &str) -> RParam {
        RParam { i: 0, s: s.to_string(), d: Dec { v: Big::zero(), s: 0 } }
    }

    fn dec(d: Dec) -> RParam {
        RParam { i: 0, s: String::new(), d }
    }
}

#[derive(Clone, Copy)]
enum Typ {
    Int,
    Dec,
    Date,
    Mask,
    Str,
}

#[derive(Clone, Copy)]
struct RSpec {
    typ: Typ,
    lo: i64,
    hi: i64,
    def: Option<i64>,
}

fn ri(lo: i64, hi: i64, def: Option<i64>) -> RSpec {
    RSpec { typ: Typ::Int, lo, hi, def }
}

fn rt(typ: Typ) -> RSpec {
    RSpec { typ, lo: 0, hi: 0, def: None }
}

type RuleFn = fn(&str, &[RParam]) -> Res<bool>;

pub(super) struct RuleDef {
    spec: Vec<RSpec>,
    list: bool, // in / notin: 引数が 1 個以上の可変長
    pub code: i64,
    pub f: Option<RuleFn>, // required は None
}

fn len_of(v: &str, unit: i64) -> Option<i64> {
    text_length(v, unit).ok().map(|n| n as i64)
}

fn date_iso(v: &str) -> Option<String> {
    dates_text::parse_date(strip(v)).ok().map(|d| d.to_string())
}

fn bool_ok(v: &str) -> bool {
    parse_bool(v).map(|b| b.is_some()).unwrap_or(false)
}

/// v を数に読んで bound と比べる（-1・0・1）。読めなければ None
fn num_cmp(v: &str, bound: &Dec) -> Option<i32> {
    read_number(v, 0).ok().map(|d| dec_cmp(&d, bound))
}

pub(super) fn rule_def(kind: &str) -> Option<RuleDef> {
    let d = |spec: Vec<RSpec>, code: i64, f: Option<RuleFn>| Some(RuleDef { spec, list: false, code, f });
    match kind {
        "required" => d(vec![], 101, None),
        "int" => d(vec![], 111, Some(|v, _| Ok(is_integer_inner(v)))),
        "decimal" => d(vec![ri(1, 38, None), ri(0, 38, None)], 112, Some(|v, p| is_decimal_inner(v, p[0].i, p[1].i))),
        "date" => d(vec![ri(0, 2, Some(0))], 113, Some(|v, p| is_date_inner(v, p[0].i))),
        "time" => d(vec![ri(0, 2, Some(0))], 114, Some(|v, p| is_time_inner(v, p[0].i))),
        "yearmonth" => d(vec![], 115, Some(|v, _| Ok(is_year_month_inner(v)))),
        "bool" => d(vec![], 116, Some(|v, _| Ok(bool_ok(v)))),
        "postal" => d(vec![ri(0, 1, Some(0))], 117, Some(|v, p| is_postal_inner(v, p[0].i))),
        "phone" => d(vec![], 118, Some(|v, _| Ok(number::phone::is_valid_phone(v)))),
        "email" => d(vec![ri(0, 1, Some(0))], 119, Some(|v, p| is_email_inner(v, p[0].i))),
        "charset" => d(vec![ri(1, 2047, None)], 120, Some(|v, p| is_charset_inner(v, p[0].i))),
        "cp932" => d(vec![], 121, Some(|v, _| Ok(len_of(v, 1).is_some()))),
        "mynumber" => d(vec![], 131, Some(|v, _| Ok(number::check_digits::is_valid_my_number(v)))),
        "corpno" => d(vec![], 132, Some(|v, _| Ok(number::check_digits::is_valid_corporate_number(v)))),
        "invoice" => d(vec![], 133, Some(|v, _| Ok(number::check_digits::is_valid_invoice_number(v)))),
        "gtin" => d(vec![], 134, Some(|v, _| Ok(number::check_digits::is_valid_gtin(v)))),
        "luhn" => d(vec![], 135, Some(|v, _| Ok(number::check_digits::is_valid_luhn(v)))),
        "maxlen" => d(vec![ri(0, MAX_LEN, None), ri(0, 2, Some(0))], 141, Some(|v, p| Ok(len_of(v, p[1].i).is_some_and(|n| n <= p[0].i)))),
        "minlen" => d(vec![ri(0, MAX_LEN, None), ri(0, 2, Some(0))], 142, Some(|v, p| Ok(len_of(v, p[1].i).is_some_and(|n| n >= p[0].i)))),
        "len" => d(vec![ri(0, MAX_LEN, None), ri(0, 2, Some(0))], 143, Some(|v, p| Ok(len_of(v, p[1].i).is_some_and(|n| n == p[0].i)))),
        "min" => d(vec![rt(Typ::Dec)], 151, Some(|v, p| Ok(num_cmp(v, &p[0].d).is_some_and(|c| c == 0 || c == 1)))),
        "max" => d(vec![rt(Typ::Dec)], 152, Some(|v, p| Ok(num_cmp(v, &p[0].d).is_some_and(|c| c == -1 || c == 0)))),
        "datemin" => d(vec![rt(Typ::Date)], 153, Some(|v, p| Ok(date_iso(v).is_some_and(|s| s >= p[0].s)))),
        "datemax" => d(vec![rt(Typ::Date)], 154, Some(|v, p| Ok(date_iso(v).is_some_and(|s| s <= p[0].s)))),
        "mask" => d(vec![rt(Typ::Mask)], 161, Some(|v, p| matches_mask_inner(v, &p[0].s))),
        "prefix" => d(vec![rt(Typ::Str)], 162, Some(|v, p| Ok(v.starts_with(p[0].s.as_str())))),
        "suffix" => d(vec![rt(Typ::Str)], 163, Some(|v, p| Ok(v.ends_with(p[0].s.as_str())))),
        "in" => Some(RuleDef { spec: vec![], list: true, code: 171, f: Some(|v, p| Ok(p.iter().any(|x| x.s == v))) }),
        "notin" => Some(RuleDef { spec: vec![], list: true, code: 172, f: Some(|v, p| Ok(!p.iter().any(|x| x.s == v))) }),
        _ => None,
    }
}

pub(super) fn norm_rule_params(kind: &str, params: &[String]) -> Res<Vec<RParam>> {
    let rd = rule_def(kind).ok_or_else(|| invalid("不正な値です").with_code(ec::UNKNOWN_RULE))?;
    if rd.list {
        if params.is_empty() {
            return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
        }
        return Ok(params.iter().map(|p| RParam::string(p)).collect());
    }
    if params.len() > rd.spec.len() {
        return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
    }
    let mut out: Vec<RParam> = Vec::with_capacity(rd.spec.len());
    for (i, sp) in rd.spec.iter().enumerate() {
        if i >= params.len() {
            match (sp.typ, sp.def) {
                (Typ::Int, Some(d)) => {
                    out.push(RParam::int(d));
                    continue;
                }
                _ => return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM)),
            }
        }
        let p = &params[i];
        match sp.typ {
            Typ::Dec => out.push(RParam::dec(read_number(p, 0)?)),
            Typ::Date => {
                if date_parts(p, "-").is_none() {
                    return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
                }
                out.push(RParam::string(p));
            }
            Typ::Mask => {
                mask_parse(p)?;
                if p.is_empty() {
                    return Err(invalid("不正な値です").with_code(ec::BAD_MASK));
                }
                out.push(RParam::string(p));
            }
            Typ::Int => {
                if !is_dig(p) || p.len() > 9 || atoi(p) < sp.lo || atoi(p) > sp.hi {
                    return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
                }
                out.push(RParam::int(atoi(p)));
            }
            Typ::Str => {
                if p.is_empty() {
                    return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
                }
                out.push(RParam::string(p));
            }
        }
    }
    if kind == "decimal" && out[1].i > out[0].i {
        return Err(invalid("不正な値です").with_code(ec::BAD_RULE_PARAM));
    }
    Ok(out)
}

pub(super) struct RuleP {
    pub kind: String,
    pub p: Vec<RParam>,
}

pub(super) fn prep_rules(rs: &[Vec<String>]) -> Res<BTreeMap<i64, Vec<RuleP>>> {
    if rs.len() > 10000 {
        return Err(range().with_code(ec::TOO_MANY_RULES));
    }
    let mut cols: BTreeMap<i64, Vec<RuleP>> = BTreeMap::new();
    for (idx, r) in rs.iter().enumerate() {
        let w = format!("rules:{}", idx + 1);
        if r.len() < 2 || !is_dig(&r[0]) || r[0].len() > 4 || r[0].starts_with('0') || atoi(&r[0]) > MAX_COLS {
            return Err(invalid_w(&w, "").with_code(ec::BAD_RULE_ROW));
        }
        let p = norm_rule_params(&r[1], &r[2..]).map_err(|e| if crate::migrate::err_kind(&e) == "INVALID" { invalid_w(&w, "").inherit(&e) } else { invalid_w(&w, "").with_code(ec::BAD_RULE_ROW) })?;
        cols.entry(atoi(&r[0])).or_default().push(RuleP { kind: r[1].clone(), p });
    }
    Ok(cols)
}

/// 理由の番号と日本語の一覧
pub fn reasons() -> Res<Vec<Vec<String>>> {
    Ok(REASON_CODES.iter().map(|&k| vec![k.to_string(), reason(k).to_string()]).collect())
}

/// 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）
pub fn check_value(text: &str, kind: &str, params: &[String]) -> Res<i64> {
    check_value_body(text, kind, params)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_RULE_CHECK_VALUE, &[&text, &kind, &params]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_value_body(text: &str, kind: &str, params: &[String]) -> Res<i64> {
    let p = norm_rule_params(kind, params)?;
    if kind == "required" {
        return Ok(if strip(text).is_empty() { 101 } else { 0 });
    }
    if strip(text).is_empty() {
        return Ok(0);
    }
    let rd = rule_def(kind).ok_or_else(|| invalid("不正な値です").with_code(ec::UNKNOWN_RULE))?;
    let ok = rd.f.map(|f| f(text, &p).unwrap_or(false)).unwrap_or(false);
    Ok(if ok { 0 } else { rd.code })
}

/// 検査の定義の誤りを調べる
pub fn check_rules(rs: &[Vec<String>]) -> Res<i64> {
    check_rules_body(rs).map_err(|e| e.look(crate::validate::error_codes::LOOK_RULE_CHECK_RULES, &[&rs]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_rules_body(rs: &[Vec<String>]) -> Res<i64> {
    prep_rules(rs)?;
    Ok(rs.len() as i64)
}
