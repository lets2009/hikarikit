//! JP Hikari Kit WebAssembly 版の窓口。
//!
//! Rust 版（`../rust`）の「実行役」（`rust/runner/`。docs/runner-protocol.md）の関数の表と値の読み書きを
//! そのまま取り込み、1 行の呼び出し（`関数の id<TAB>引数…`）を受けて 1 行の応答（`OK<TAB>値` か
//! `ERR<TAB>!エラー<TAB>メッセージ`）を返す。JavaScript 側（`js/`）が型つきの API に包む。
//! 外部クレート・wasm-bindgen は使わない。
//!
//! 書き出す関数（C の ABI）:
//! - `uf_alloc(n)` / `uf_free(p, n)` … JavaScript が文字列を渡すためのメモリの確保・解放
//! - `uf_call(p, n)` … UTF-8 の 1 行を処理して、応答の先頭のアドレスを返す。長さは `uf_result_len()`。
//!   応答は次の `uf_call` まで有効（JavaScript はすぐに読み出して使う）
//!
//! モジュールごとの `mod` と登録の行は、行末の `// @mod:名前` で表に入る（rust/runner/main.rs と同じ）。
//! 組み立てツールは、選ばれなかったモジュールのこの行を消す。
#![allow(dead_code)]

#[path = "../../rust/runner/proto.rs"]
mod proto;

#[path = "../../rust/runner/m_dates.rs"] mod m_dates; // @mod:dates
#[path = "../../rust/runner/m_dates_calc.rs"] mod m_dates_calc; // @mod:dates_calc
#[path = "../../rust/runner/m_dates_calendar.rs"] mod m_dates_calendar; // @mod:dates_calendar
#[path = "../../rust/runner/m_dates_text.rs"] mod m_dates_text; // @mod:dates_text
#[path = "../../rust/runner/m_doitsu.rs"] mod m_doitsu; // @mod:doitsu
#[path = "../../rust/runner/m_money.rs"] mod m_money; // @mod:money
#[path = "../../rust/runner/m_nayose.rs"] mod m_nayose; // @mod:nayose
#[path = "../../rust/runner/m_number.rs"] mod m_number; // @mod:number
#[path = "../../rust/runner/m_text.rs"] mod m_text; // @mod:text
#[path = "../../rust/runner/m_tsugo.rs"] mod m_tsugo; // @mod:tsugo

#[path = "../../rust/runner/m_aggregate.rs"] mod m_aggregate; // @mod:aggregate
#[path = "../../rust/runner/m_allocate.rs"] mod m_allocate; // @mod:allocate
#[path = "../../rust/runner/m_bizcore.rs"] mod m_bizcore; // @mod:bizcore
#[path = "../../rust/runner/m_codemap.rs"] mod m_codemap; // @mod:codemap
#[path = "../../rust/runner/m_csv.rs"] mod m_csv; // @mod:csv
#[path = "../../rust/runner/m_dates_terms.rs"] mod m_dates_terms; // @mod:dates_terms
#[path = "../../rust/runner/m_decimal_format.rs"] mod m_decimal_format; // @mod:decimal_format
#[path = "../../rust/runner/m_delta.rs"] mod m_delta; // @mod:delta
#[path = "../../rust/runner/m_encoding.rs"] mod m_encoding; // @mod:encoding
#[path = "../../rust/runner/m_fixed.rs"] mod m_fixed; // @mod:fixed
#[path = "../../rust/runner/m_hiercode.rs"] mod m_hiercode; // @mod:hiercode
#[path = "../../rust/runner/m_migrate.rs"] mod m_migrate; // @mod:migrate
#[path = "../../rust/runner/m_numtext.rs"] mod m_numtext; // @mod:numtext
#[path = "../../rust/runner/m_out.rs"]
mod m_out;
#[path = "../../rust/runner/m_ranking.rs"] mod m_ranking; // @mod:ranking
#[path = "../../rust/runner/m_ratio.rs"] mod m_ratio; // @mod:ratio
#[path = "../../rust/runner/m_reconcile_totals.rs"] mod m_reconcile_totals; // @mod:reconcile_totals
#[path = "../../rust/runner/m_report.rs"] mod m_report; // @mod:report
#[path = "../../rust/runner/m_stats.rs"] mod m_stats; // @mod:stats
#[path = "../../rust/runner/m_text_check.rs"] mod m_text_check; // @mod:text_check
#[path = "../../rust/runner/m_time.rs"] mod m_time; // @mod:time
#[path = "../../rust/runner/m_tree.rs"] mod m_tree; // @mod:tree
#[path = "../../rust/runner/m_validate.rs"] mod m_validate; // @mod:validate
#[path = "../../rust/runner/m_xdate.rs"] mod m_xdate; // @mod:dates_calc

use proto::{parse_value, Entry, E, NULL};
use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet};

const VERSION: &str = env!("CARGO_PKG_VERSION");

/// 拡充の新しいモジュールの関数（long の引数の −2^63 を !INVALID にする。docs/boundary-rules.md §3.1）
fn load_expansion() -> Vec<Entry> {
    #[allow(unused_mut)]
    let mut all: Vec<Entry> = Vec::new();
    all.extend(m_numtext::entries()); // @mod:numtext
    all.extend(m_decimal_format::entries()); // @mod:decimal_format
    all.extend(m_allocate::entries()); // @mod:allocate
    all.extend(m_csv::entries()); // @mod:csv
    all.extend(m_encoding::entries()); // @mod:encoding
    all.extend(m_fixed::entries()); // @mod:fixed
    all.extend(m_text_check::entries()); // @mod:text_check
    all.extend(m_time::entries()); // @mod:time
    all.extend(m_dates_terms::entries()); // @mod:dates_terms
    all.extend(m_migrate::entries()); // @mod:migrate
    all.extend(m_codemap::entries()); // @mod:codemap
    all.extend(m_reconcile_totals::entries()); // @mod:reconcile_totals
    all.extend(m_delta::entries()); // @mod:delta
    all.extend(m_validate::entries()); // @mod:validate
    all.extend(m_stats::entries()); // @mod:stats
    all.extend(m_ranking::entries()); // @mod:ranking
    all.extend(m_aggregate::entries()); // @mod:aggregate
    all.extend(m_ratio::entries()); // @mod:ratio
    all.extend(m_tree::entries()); // @mod:tree
    all.extend(m_hiercode::entries()); // @mod:hiercode
    all.extend(m_report::entries()); // @mod:report
    all
}

fn load_functions() -> (BTreeMap<&'static str, Entry>, BTreeSet<&'static str>) {
    #[allow(unused_mut)]
    let mut all: Vec<Entry> = Vec::new();
    all.extend(m_dates::entries()); // @mod:dates
    all.extend(m_text::entries()); // @mod:text
    all.extend(m_number::entries()); // @mod:number
    all.extend(m_money::entries()); // @mod:money
    all.extend(m_nayose::entries()); // @mod:nayose
    all.extend(m_tsugo::entries()); // @mod:tsugo
    all.extend(m_doitsu::entries()); // @mod:doitsu
    all.extend(m_dates_calc::entries()); // @mod:dates_calc
    all.extend(m_dates_text::entries()); // @mod:dates_text
    all.extend(m_dates_calendar::entries()); // @mod:dates_calendar
    let exp = load_expansion();
    let ids: BTreeSet<&'static str> = exp.iter().map(|e| e.id).collect();
    all.extend(exp);
    (all.into_iter().map(|e| (e.id, e)).collect(), ids)
}

fn one_line(s: &str) -> String {
    s.replace(['\t', '\r', '\n'], " ")
}

fn proto_err(m: &str) -> String {
    format!("ERR\t!PROTOCOL\t{}", one_line(m))
}

/// 1 行を処理して、返す 1 行（改行なし）を返す（rust/runner/main.rs の `handle` と同じ取り決め）。
fn handle(line: &str, funcs: &BTreeMap<&'static str, Entry>, exp: &BTreeSet<&'static str>) -> String {
    if line == "!hello" {
        return format!("OK\thikarikit-runner\twasm\t{}\t{}", VERSION, funcs.len());
    }
    if line == "!list" {
        return format!("OK\t{}", funcs.keys().copied().collect::<Vec<_>>().join("|"));
    }
    let fields: Vec<&str> = line.split('\t').collect();
    let entry = match funcs.get(fields[0]) {
        Some(e) => e,
        None => return proto_err(&format!("この実行役にない関数です: {}", fields[0])),
    };
    let types: Vec<&str> = entry.types.split_whitespace().collect();
    let raw = &fields[1..];
    let required = types.iter().rposition(|t| !t.ends_with('?')).map_or(0, |i| i + 1);
    if raw.len() < required || raw.len() > types.len() {
        return proto_err(&format!(
            "引数の数が違います（{}〜{} 個。受け取ったのは {} 個）",
            required,
            types.len(),
            raw.len()
        ));
    }
    let mut args = Vec::with_capacity(types.len());
    for (i, t) in types.iter().enumerate() {
        let optional = t.ends_with('?');
        let t = t.trim_end_matches('?');
        if i >= raw.len() || raw[i] == NULL {
            if !optional {
                return proto_err(&format!("{} 番目の引数は省略できません", i + 1));
            }
            args.push(proto::Val::Null);
        } else {
            match parse_value(t, raw[i]) {
                Ok(v) => args.push(v),
                Err(E::Proto(m)) => return proto_err(&m),
                Err(E::Err(code, m)) => return format!("ERR\t{}\t{}", code, one_line(&m)),
            }
        }
    }
    if exp.contains(entry.id) {
        for (t, a) in types.iter().zip(args.iter()) {
            if t.trim_end_matches('?') == "long" && a.opt_int() == Some(i64::MIN) {
                return format!("ERR\t!INVALID\t[{}] 64 ビットの最小値は受けません", hikarikit::com_error_codes::INT64_MIN);
            }
        }
    }
    match (entry.f)(&args) {
        Ok(v) => format!("OK\t{}", v),
        Err(E::Proto(m)) => proto_err(&m),
        Err(E::Err(code, m)) => format!("ERR\t{}\t{}", code, one_line(&m)),
    }
}

thread_local! {
    static FUNCS: (BTreeMap<&'static str, Entry>, BTreeSet<&'static str>) = load_functions();
    static RESULT: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) };
}

/// n バイトの領域を確保して先頭のアドレスを返す。
#[no_mangle]
pub extern "C" fn uf_alloc(n: usize) -> *mut u8 {
    let mut v: Vec<u8> = Vec::with_capacity(n.max(1));
    let p = v.as_mut_ptr();
    std::mem::forget(v);
    p
}

/// `uf_alloc(n)` で確保した領域を返す。
///
/// # Safety
/// `p` は `uf_alloc(n)` が返したアドレスで、まだ解放していないこと。
#[no_mangle]
pub unsafe extern "C" fn uf_free(p: *mut u8, n: usize) {
    drop(Vec::from_raw_parts(p, 0, n.max(1)));
}

/// UTF-8 の 1 行（p から n バイト）を処理し、応答（UTF-8）の先頭のアドレスを返す。
///
/// # Safety
/// `p` から `n` バイトが読めること。
#[no_mangle]
pub unsafe extern "C" fn uf_call(p: *const u8, n: usize) -> *const u8 {
    let bytes = std::slice::from_raw_parts(p, n);
    let line = String::from_utf8_lossy(bytes);
    let out = FUNCS.with(|f| handle(&line, &f.0, &f.1));
    RESULT.with(|r| {
        let mut r = r.borrow_mut();
        *r = out.into_bytes();
        r.as_ptr()
    })
}

/// 直前の `uf_call` の応答のバイト数。
#[no_mangle]
pub extern "C" fn uf_result_len() -> usize {
    RESULT.with(|r| r.borrow().len())
}
