//! JP Hikari Kit Rust 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
//!
//! 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
//! 「ERR<TAB>!エラー<TAB>メッセージ」を返す。外部クレートなし。
//! 選ばれていないモジュール（クレートに無いモジュール）の関数は !PROTOCOL で断る。
//!
//! モジュールごとのファイル（m_*.rs）は、下の `// @mod:名前` の行で表に入る。
//! 組み立てツールは、選ばれなかったモジュールのこの行（と lib.rs の `pub mod`）を消す。
//!
//! 使い方: `cargo build --release --bin hikarikit-runner` のあと `target/release/hikarikit-runner`

mod proto;

mod m_dates; // @mod:dates
mod m_dates_calc; // @mod:dates_calc
mod m_dates_calendar; // @mod:dates_calendar
mod m_dates_text; // @mod:dates_text
mod m_doitsu; // @mod:doitsu
mod m_money; // @mod:money
mod m_nayose; // @mod:nayose
mod m_number; // @mod:number
mod m_text; // @mod:text
mod m_tsugo; // @mod:tsugo

// 拡充の新しいモジュール（docs/porting-guide-4.md）。内部の共通部品 bizcore の実行役側（エラーの書き方）
mod m_bizcore; // @mod:bizcore
mod m_out;
mod m_report; // @mod:report
mod m_hiercode; // @mod:hiercode
mod m_tree; // @mod:tree
mod m_ratio; // @mod:ratio
mod m_aggregate; // @mod:aggregate
mod m_ranking; // @mod:ranking
mod m_stats; // @mod:stats
mod m_validate; // @mod:validate
mod m_delta; // @mod:delta
mod m_reconcile_totals; // @mod:reconcile_totals
mod m_codemap; // @mod:codemap
mod m_migrate; // @mod:migrate
mod m_xdate; // @mod:dates_calc
mod m_dates_terms; // @mod:dates_terms
mod m_time; // @mod:time
mod m_text_check; // @mod:text_check
mod m_fixed; // @mod:fixed
mod m_encoding; // @mod:encoding
mod m_csv; // @mod:csv
mod m_allocate; // @mod:allocate
mod m_decimal_format; // @mod:decimal_format
mod m_numtext; // @mod:numtext

use proto::{parse_value, Entry, E, NULL};
use std::collections::{BTreeMap, BTreeSet};
use std::io::{BufRead, Write};
use std::panic::{catch_unwind, AssertUnwindSafe};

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

/// 呼べる関数の表（id から引く）と、拡充の新しいモジュールの関数の id の集まり
fn load_functions() -> (BTreeMap<&'static str, Entry>, BTreeSet<&'static str>) {
    #[allow(unused_mut)]
    let mut all: Vec<Entry> = Vec::new();
    all.extend(m_dates::entries()); // @mod:dates
    all.extend(m_text::entries()); // @mod:text
    all.extend(m_number::entries()); // @mod:number
    all.extend(m_money::entries()); // @mod:money
    all.extend(m_nayose::entries()); // @mod:nayose
    all.extend(m_doitsu::entries()); // @mod:doitsu
    all.extend(m_tsugo::entries()); // @mod:tsugo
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

/// 1 行を処理して、返す 1 行（改行なし）を返す。None は終了。
fn handle(line: &str, funcs: &BTreeMap<&'static str, Entry>, exp: &BTreeSet<&'static str>) -> Option<String> {
    if line == "!quit" {
        return None;
    }
    if line == "!hello" {
        return Some(format!("OK\thikarikit-runner\trust\t{}\t{}", VERSION, funcs.len()));
    }
    if line == "!list" {
        return Some(format!("OK\t{}", funcs.keys().copied().collect::<Vec<_>>().join("|")));
    }
    let fields: Vec<&str> = line.split('\t').collect();
    let entry = match funcs.get(fields[0]) {
        Some(e) => e,
        None => return Some(proto_err(&format!("この実行役にない関数です: {}", fields[0]))),
    };
    let types: Vec<&str> = entry.types.split_whitespace().collect();
    let raw = &fields[1..];
    let required = types
        .iter()
        .rposition(|t| !t.ends_with('?'))
        .map_or(0, |i| i + 1);
    if raw.len() < required || raw.len() > types.len() {
        return Some(proto_err(&format!(
            "引数の数が違います（{}〜{} 個。受け取ったのは {} 個）",
            required,
            types.len(),
            raw.len()
        )));
    }
    let mut args = Vec::with_capacity(types.len());
    for (i, t) in types.iter().enumerate() {
        let optional = t.ends_with('?');
        let t = t.trim_end_matches('?');
        if i >= raw.len() || raw[i] == NULL {
            if !optional {
                return Some(proto_err(&format!("{} 番目の引数は省略できません", i + 1)));
            }
            args.push(proto::Val::Null);
        } else {
            match parse_value(t, raw[i]) {
                Ok(v) => args.push(v),
                Err(E::Proto(m)) => return Some(proto_err(&m)),
                Err(E::Err(code, m)) => return Some(format!("ERR\t{}\t{}", one_line(&code), one_line(&m))),
            }
        }
    }
    if exp.contains(entry.id) {
        for (t, a) in types.iter().zip(args.iter()) {
            if t.trim_end_matches('?') == "long" && a.opt_int() == Some(i64::MIN) {
                return Some(format!("ERR\t!INVALID\t[{}] 64 ビットの最小値は受けません", hikarikit::com_error_codes::INT64_MIN));
            }
        }
    }
    let f = entry.f;
    let r = catch_unwind(AssertUnwindSafe(|| f(&args)));
    Some(match r {
        Ok(Ok(v)) => format!("OK\t{}", v),
        Ok(Err(E::Proto(m))) => proto_err(&m),
        Ok(Err(E::Err(code, m))) => format!("ERR\t{}\t{}", one_line(&code), one_line(&m)),
        Err(p) => {
            let m = p
                .downcast_ref::<String>()
                .cloned()
                .or_else(|| p.downcast_ref::<&str>().map(|s| s.to_string()))
                .unwrap_or_default();
            format!("ERR\t!INTERNAL\t{}", one_line(&format!("panic: {}", m)))
        }
    })
}

fn main() {
    // 1 行の失敗は ERR で返す。panic のメッセージを標準エラーに出さない
    std::panic::set_hook(Box::new(|_| {}));
    let (funcs, exp) = load_functions();
    let stdin = std::io::stdin();
    let mut input = stdin.lock();
    let stdout = std::io::stdout();
    let mut out = stdout.lock();
    let mut buf = Vec::new();
    loop {
        buf.clear();
        match input.read_until(b'\n', &mut buf) {
            Ok(0) | Err(_) => break,
            Ok(_) => {}
        }
        if buf.last() == Some(&b'\n') {
            buf.pop();
        }
        let line = String::from_utf8_lossy(&buf);
        match handle(&line, &funcs, &exp) {
            None => break,
            Some(s) => {
                if out.write_all(s.as_bytes()).and_then(|_| out.write_all(b"\n")).and_then(|_| out.flush()).is_err() {
                    break;
                }
            }
        }
    }
}
