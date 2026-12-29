//! データ移行の変換（migrate）: 数・真偽・空・長さのゆれの読み取りと、表の一括変換。
//!
//! 内部の部品（表・セルの取り出し・オプションの読み取り・数の読み取り・場所つきのエラー）は codemap・reconcile_totals・delta・validate も使う。
//! 設計書 docs/migrate-design.md・説明書 docs/migrate.md。手本は Python 版 python/hikarikit/migrate/（_core.py）。
//! 依存は bizcore・dates・dates_text・nayose・number・text。関数 id `migrate.value.parse_number` → [`value::parse_number`]。

pub mod error_codes;
pub mod convert;
pub mod value;

use crate::com_error_detail::Look;
use crate::bizcore::{
    big_round_div, fullwidth_ascii_to_half, invalid, invalid_w, is_ascii_digits, parse_err, parse_spec, range, spec_int, Big,
    Error, IntOpt, Res, Spec,
};
use crate::dates::DateError;
use crate::migrate::error_codes as ec;

/// 表の行数の上限
pub const MAX_ROWS: usize = 2_000_000;
/// 列番号・定義の規則の数の上限
pub const MAX_COLS: i64 = 1000;
/// 長さ・幅・桁位置の引数の上限
pub const MAX_LEN: i64 = 1_000_000;
/// 小数の桁数の合計の上限
pub const MAX_DIGITS: usize = 38;
/// 合計の小数点以下の桁数の上限
pub const MAX_SCALE_SUM: usize = 9;
/// 一覧の要素数の上限
pub const MAX_LIST: usize = 1_000_000;
/// 空白として扱う文字（前後を取る・空の判定）
pub const WS: &str = " \t\r\n　";

/// 64 ビット符号つき整数の最大（合計の答えの範囲）
pub fn i63() -> Big {
    Big::from_i64(i64::MAX)
}

// ---------------------------------------------------------------- エラー

/// 日付の部品のエラーを、種類を変えずに bizcore のエラーにする
pub fn de(e: DateError) -> Error {
    Error::from_kind_name(e.kind().name(), e.message(), None)
}

/// エラーを実行役の書き方（!INVALID@場所 など）にする
pub fn code_of(e: &Error) -> String {
    e.code()
}

/// エラーの種類の名前（RANGE・INVALID・PARSE・PROTOCOL）
pub fn err_kind(e: &Error) -> &'static str {
    e.kind().name()
}

/// 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
/// !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（場所 @ は !INVALID だけ）
pub fn at(e: &Error, where_: &str) -> Error {
    if err_kind(e) == "RANGE" {
        return crate::bizcore::range_msg("").inherit(e);
    }
    if err_kind(e) == "PARSE" {
        // 種類が !INVALID に変わるので、元の番号は引き継げない（番号の種類は 1 つ）
        return invalid_w(where_, "").with_code(ec::CELL_UNREADABLE);
    }
    invalid_w(where_, "").inherit(e)
}

/// 既存のモジュール（日付以外）の関数の結果を受ける。そのモジュールの誤りは !INVALID にする
pub fn lib<T, E: std::fmt::Display>(r: Result<T, E>) -> Res<T> {
    // そのモジュールの番号を引き継ぐ（文面の先頭の `[番号] ` を読む）
    r.map_err(|e| invalid(&e.to_string()))
}

/// 日付の関数の結果を受ける（日付の誤りは種類を変えない）
pub fn lib_date<T>(r: Result<T, DateError>) -> Res<T> {
    r.map_err(de)
}

// ---------------------------------------------------------------- 文字・オプション

/// 前後の空白（WS）を取る
pub fn strip(s: &str) -> &str {
    s.trim_matches(|c| WS.contains(c))
}

/// 英大文字だけを小文字にする
pub fn ascii_lower(s: &str) -> String {
    s.chars().map(|c| c.to_ascii_lowercase()).collect()
}

/// 1 文字以上の ASCII の数字だけか
pub fn is_dig(s: &str) -> bool {
    is_ascii_digits(s)
}

/// 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）
pub fn fold_key(s: &str, flags: i64) -> String {
    let mut s = s.to_string();
    if flags & 2 != 0 {
        s = fullwidth_ascii_to_half(&s);
    }
    if flags & 1 != 0 {
        s = strip(&s).to_string();
    }
    if flags & 4 != 0 {
        s = ascii_lower(&s);
    }
    s
}

/// 名前=値;…（bizcore の spec と同じ決まり）
pub fn parse_opts(spec: &str, allowed: &[&str], required: &[&str]) -> Res<Spec> {
    parse_spec(spec, allowed, required)
}

/// spec の整数（-?[0-9]+・18 桁まで）。無ければ def（None なら !INVALID@名前）。形・範囲の誤りは !INVALID@名前
pub fn opt_int(o: &Spec, name: &str, lo: i64, hi: i64, def: Option<i64>) -> Res<i64> {
    spec_int(o, name, IntOpt::new(lo, hi, def))
}

/// 1,3,5 の列番号の並び（1〜1000・重なりなし）。無ければ None。誤りは !INVALID@名前
pub fn opt_cols(o: &Spec, name: &str, maxn: usize) -> Res<Option<Vec<i64>>> {
    match o.get(name) {
        None => Ok(None),
        Some(v) => Ok(Some(parse_cols(v, name, maxn)?)),
    }
}

/// 列番号の並び
pub fn parse_cols(v: &str, where_: &str, maxn: usize) -> Res<Vec<i64>> {
    let parts: Vec<&str> = v.split(',').collect();
    if parts.len() > maxn {
        return Err(invalid_w(where_, "").with_code(ec::BAD_COLUMN_LIST));
    }
    let mut out: Vec<i64> = Vec::new();
    for p in parts {
        if !is_dig(p) || p.len() > 4 || p.starts_with('0') {
            return Err(invalid_w(where_, "").with_code(ec::BAD_COLUMN_LIST));
        }
        let n = atoi(p);
        if !(1..=MAX_COLS).contains(&n) || out.contains(&n) {
            return Err(invalid_w(where_, "").with_code(ec::BAD_COLUMN_LIST));
        }
        out.push(n);
    }
    Ok(out)
}

/// ASCII の数字だけの文字列を整数にする（長さは呼ぶ側が先に制限する）
pub fn atoi(s: &str) -> i64 {
    s.bytes().fold(0i64, |n, b| n * 10 + (b - b'0') as i64)
}

/// 表の行数の上限
pub fn check_table(t: &[Vec<String>]) -> Res<()> {
    if t.len() > MAX_ROWS {
        return Err(range().with_code(ec::TOO_MANY_ROWS));
    }
    Ok(())
}

/// 1 始まりの列番号のセル。行が短ければ空
pub fn cell(row: &[String], c: i64) -> &str {
    if c >= 1 && (c as usize) <= row.len() {
        &row[c as usize - 1]
    } else {
        ""
    }
}

/// 表の最大の幅
pub fn width(t: &[Vec<String>]) -> usize {
    t.iter().map(|r| r.len()).max().unwrap_or(0)
}

/// 列番号の確かめ（1 未満は !INVALID・1000 超は !RANGE）
pub fn need_col(c: i64) -> Res<i64> {
    if c < 1 {
        return Err(invalid("不正な値です").with_code(ec::BAD_COLUMN_NUMBER));
    }
    if c > MAX_COLS {
        return Err(range().with_code(ec::COLUMN_TOO_LARGE));
    }
    Ok(c)
}

/// 行番号つきの行
pub struct Row<'a> {
    /// 1 始まりの行番号
    pub n: usize,
    pub row: &'a [String],
}

/// 見出し（header なら 1 行目）を除いた行（行番号つき）
pub fn data_rows(table: &[Vec<String>], header: bool) -> Res<Vec<Row<'_>>> {
    check_table(table)?;
    Ok(table
        .iter()
        .enumerate()
        .filter(|(i, _)| !(header && *i == 0))
        .map(|(i, r)| Row { n: i + 1, row: r })
        .collect())
}

// ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）

/// (符号つき整数, 小数点以下の桁数)
#[derive(Clone, Debug)]
pub struct Dec {
    pub v: Big,
    pub s: usize,
}

/// 数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。
///
/// 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: 1234 1,234（3 桁区切りだけ）12.50 +5 -5 −5 △5 ▲5 (1,234) ¥1,234 1,234円 5-（末尾のマイナス）-¥5。
/// 負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・
/// 2 小数点以下の末尾の 0 を落とす
pub fn read_number(text: &str, mode: i64) -> Res<Dec> {
    let s = fullwidth_ascii_to_half(text).replace(['－', '−'], "-").replace('￥', "¥").replace('，', ",");
    let mut s: &str = strip(&s);
    let bad = || parse_err("読み取れません").with_code(ec::NUMBER_UNREADABLE);
    let mut neg = 0;
    if s.len() >= 2 && s.starts_with('(') && s.ends_with(')') {
        neg += 1;
        s = strip(&s[1..s.len() - 1]);
    }
    if let Some(r) = s.strip_prefix('△').or_else(|| s.strip_prefix('▲')) {
        neg += 1;
        s = strip(r);
    }
    if s.starts_with('+') || s.starts_with('-') {
        if s.starts_with('-') {
            neg += 1;
        }
        s = strip(&s[1..]);
    }
    if let Some(r) = s.strip_prefix('¥') {
        s = strip(r);
        if s.starts_with('+') || s.starts_with('-') {
            if s.starts_with('-') {
                neg += 1;
            }
            s = strip(&s[1..]);
        }
    }
    if let Some(r) = s.strip_suffix('円') {
        s = strip(r);
    }
    if let Some(r) = s.strip_suffix('-') {
        neg += 1;
        s = strip(r);
    }
    if neg > 1 || s.is_empty() {
        return Err(bad());
    }
    let (mut ip, mut fp) = (s.to_string(), String::new());
    if let Some(i) = s.find('.') {
        ip = s[..i].to_string();
        fp = s[i + 1..].to_string();
        if !is_dig(&fp) {
            return Err(bad());
        }
    }
    if ip.contains(',') {
        let g: Vec<&str> = ip.split(',').collect();
        let mut ok = (1..=3).contains(&g[0].len());
        if g[1..].iter().any(|x| x.len() != 3) {
            ok = false;
        }
        if g.iter().any(|x| !is_dig(x)) {
            ok = false;
        }
        if !ok {
            return Err(bad());
        }
        ip = g.concat();
    }
    if !is_dig(&ip) {
        return Err(bad());
    }
    let mut ip = ip.trim_start_matches('0').to_string();
    if ip.is_empty() {
        ip = "0".to_string();
    }
    match mode {
        2 => fp = fp.trim_end_matches('0').to_string(),
        1 => {
            if !fp.trim_matches('0').is_empty() {
                return Err(invalid("不正な値です").with_code(ec::NOT_WHOLE_NUMBER));
            }
            fp = String::new();
        }
        _ => {}
    }
    let nd = if ip == "0" { 0 } else { ip.len() }; // 整数部が 0 だけなら 0 桁と数える
    if nd + fp.len() > MAX_DIGITS {
        return Err(range().with_code(ec::NUMBER_TOO_LONG));
    }
    let mut v = Big::parse_digits(&format!("{}{}", ip, fp)).unwrap_or_default();
    if neg > 0 && !v.is_zero() {
        v = v.neg();
    }
    Ok(Dec { v, s: fp.len() })
}

/// (整数, 桁数) → 小数の文字列（桁数どおり）
pub fn fmt_dec(v: &Big, scale: usize) -> String {
    let mut a = v.abs().to_string();
    if a.len() < scale + 1 {
        a = format!("{}{}", "0".repeat(scale + 1 - a.len()), a);
    }
    let body = if scale > 0 {
        format!("{}.{}", &a[..a.len() - scale], &a[a.len() - scale..])
    } else {
        a
    };
    if v.is_neg() {
        format!("-{}", body)
    } else {
        body
    }
}

/// 桁数 s の整数 v を桁数 n にそろえる（桁を減らすときは端数処理）
pub fn rescale(v: &Big, s: usize, n: usize, mode: i32) -> Res<Big> {
    if n >= s {
        return Ok(v.mul(&Big::pow10(n - s)));
    }
    big_round_div(v, &Big::pow10(s - n), mode)
}

/// 絶対値の桁数
pub fn n_digits(v: &Big) -> usize {
    v.abs().to_string().len()
}

/// 2 つの小数の比べ（-1・0・1）
pub fn dec_cmp(a: &Dec, b: &Dec) -> i32 {
    let s = a.s.max(b.s);
    let x = a.v.mul(&Big::pow10(s - a.s));
    let y = b.v.mul(&Big::pow10(s - b.s));
    match x.cmp(&y) {
        std::cmp::Ordering::Less => -1,
        std::cmp::Ordering::Equal => 0,
        std::cmp::Ordering::Greater => 1,
    }
}

/// (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
/// check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE
pub fn sum_scaled(vals: &[Dec], check: bool) -> Res<(Big, usize)> {
    let sc = vals.iter().map(|d| d.s).max().unwrap_or(0);
    if sc > MAX_SCALE_SUM {
        return Err(range().with_code(ec::SCALE_TOO_LARGE));
    }
    let mut total = Big::zero();
    for d in vals {
        total = total.add(&d.v.mul(&Big::pow10(sc - d.s)));
    }
    if check && total.abs() > i63() {
        return Err(range().with_code(ec::SUM_OUT_OF_RANGE));
    }
    Ok((total, sc))
}

// ---------------------------------------------------------------- 空・真偽のゆれ

const BLANK_TOKENS: [&str; 7] = ["", "null", "nil", "n/a", "-", "--", "\\n"];
const TRUE_TOKENS: [&str; 16] = [
    "1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真",
];
const FALSE_TOKENS: [&str; 14] = ["0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽"];

fn tok(s: &str) -> String {
    ascii_lower(strip(&fullwidth_ascii_to_half(s)))
}

/// 空のゆれ（空・NULL・-・n/a など）か
pub fn is_blank(text: &str) -> bool {
    BLANK_TOKENS.contains(&tok(text).as_str())
}

/// 真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれは None
pub fn parse_bool(text: &str) -> Res<Option<bool>> {
    parse_bool_body(text).map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_PARSE_BOOL, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_bool_body(text: &str) -> Res<Option<bool>> {
    let t = tok(text);
    if BLANK_TOKENS.contains(&t.as_str()) {
        return Ok(None);
    }
    if TRUE_TOKENS.contains(&t.as_str()) {
        Ok(Some(true))
    } else if FALSE_TOKENS.contains(&t.as_str()) {
        Ok(Some(false))
    } else {
        Err(invalid("不正な値です").with_code(ec::BAD_BOOL))
    }
}

// ---------------------------------------------------------------- 長さ・文字

/// 1 文字の長さ。unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。CP932 で表せない文字は !INVALID
pub fn char_len(c: char, unit: i64) -> Res<usize> {
    if unit == 0 {
        return Ok(1);
    }
    if unit == 2 {
        return Ok(c.len_utf8());
    }
    if !crate::text::cp932::is_cp932_char(c as u32) {
        return Err(invalid("不正な値です").with_code(ec::CHAR_NOT_CP932));
    }
    let u = c as u32;
    if u <= 0x7F || (0xFF61..=0xFF9F).contains(&u) {
        Ok(1)
    } else {
        Ok(2)
    }
}

/// 文字列の長さ
pub fn text_length(s: &str, unit: i64) -> Res<usize> {
    let mut n = 0;
    for c in s.chars() {
        n += char_len(c, unit)?;
    }
    Ok(n)
}

/// 単独のサロゲートを含む文字列を !INVALID にする（Rust の文字列は UTF-8 なので起きない。手本に合わせた空の確かめ）
pub fn surrogate_free(_s: &str) -> Res<()> {
    Ok(())
}

/// 文字（コードポイント）の数
pub fn rune_len(s: &str) -> usize {
    s.chars().count()
}
