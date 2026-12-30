//! 同一判定モジュール（名寄せの第 3 段）：2 件の似ている度合いの点数（[`score_pair`]）、
//! 表の中の「同じ」の束ね（[`cluster_group`]）、しきい値以上の組の一覧（[`cluster_pairs`]）。
//! 仕様は `説明書_同一判定モジュール.md`。名寄せモジュール（`hikarikit::nayose`）に依存する。浮動小数点は使わない。

pub mod error_codes;
use crate::com_error_detail::Look;
use crate::doitsu::error_codes as ec;
use crate::nayose;
use std::collections::{BTreeSet, HashMap};
use std::fmt;

/// 同一判定モジュールのエラー（spec の書き方が不正・列が範囲外・比べる組が多すぎる）。正解表の `!INVALID` に当たる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DoitsuError {
    message: String,
    code: Option<&'static str>,
}

impl DoitsuError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        DoitsuError {
            message: message.into(),
            code: None,
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }

    /// エラー番号（`HK-…`。番号の無い作り方では None）。文面の先頭にも `[番号] ` が付く
    pub fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// 別のエラーの文面（番号つき）を引き継ぐときに、その番号を持たせる（文面は変えない）
    pub(crate) fn inherit(mut self, code: Option<&'static str>) -> Self {
        self.code = code;
        self
    }

    /// エラー番号を付ける（文面の先頭に `[番号] ` を足す）
    pub fn with_code(mut self, code: &'static str) -> Self {
        if self.code.is_none() {
            self.message = format!("[{}] {}", code, self.message);
        }
        self.code = Some(code);
        self
    }
}

crate::com_error_detail::impl_look!(DoitsuError);

impl fmt::Display for DoitsuError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for DoitsuError {}

fn bad<T>(code: &'static str, msg: &str) -> Result<T, DoitsuError> {
    Err(DoitsuError::new(msg).with_code(code))
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    Exact,
    Company,
    Person,
    Kana,
    Address,
    Phone,
    Postal,
    Similar,
}

fn kind_of(s: &str) -> Option<Kind> {
    Some(match s {
        "exact" => Kind::Exact,
        "company" => Kind::Company,
        "person" => Kind::Person,
        "kana" => Kind::Kana,
        "address" => Kind::Address,
        "phone" => Kind::Phone,
        "postal" => Kind::Postal,
        "similar" => Kind::Similar,
        _ => return None,
    })
}

const MAX_FIELDS: usize = 100;
const MAX_BLOCKS: usize = 10;
const MAX_WEIGHT: u64 = 1000;
const MAX_BLOCK_LEN: u64 = 20;
const MAX_PAIRS_LIMIT: u64 = 10_000_000;
const DEFAULT_THRESHOLD: i64 = 80;
const DEFAULT_MAX_PAIRS: u64 = 1_000_000;

struct Spec {
    fields: Vec<(usize, Kind, i64)>,
    threshold: i64,
    block: Vec<(usize, Kind, usize)>,
    max_pairs: u64,
}

/// 先頭に 0 を付けない 1〜`digits` 桁の ASCII 数字だけの文字列を数にする
fn num(s: &str, digits: usize) -> Option<u64> {
    let b = s.as_bytes();
    if b.is_empty() || b.len() > digits || b[0] == b'0' || !b.iter().all(u8::is_ascii_digit) {
        return None;
    }
    s.parse().ok()
}

fn parse_spec(spec: &str, allowed: &[&str]) -> Result<Spec, DoitsuError> {
    let mut seen: HashMap<&str, &str> = HashMap::new();
    for part in spec.split(';') {
        let i = match part.find('=') {
            Some(i) => i,
            None => return bad(ec::SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ"),
        };
        let (name, value) = (&part[..i], &part[i + 1..]);
        if !allowed.contains(&name) || seen.contains_key(name) {
            return bad(ec::BAD_SPEC_NAME, "spec の名前が不正です");
        }
        seen.insert(name, value);
    }
    let fv = match seen.get("fields") {
        Some(v) => *v,
        None => return bad(ec::MISSING_FIELDS, "spec に fields がありません"),
    };
    let mut fields = Vec::new();
    for x in fv.split(',') {
        let p: Vec<&str> = x.split(':').collect();
        let ok = p.len() == 3;
        let col = if ok { num(p[0], 9) } else { None };
        let kind = if ok { kind_of(p[1]) } else { None };
        let w = if ok { num(p[2], 4) } else { None };
        match (col, kind, w) {
            (Some(c), Some(k), Some(w)) if w <= MAX_WEIGHT => fields.push((c as usize, k, w as i64)),
            _ => return bad(ec::BAD_FIELDS, "fields は 列:種類:重み を , でつなぐ"),
        }
    }
    if fields.len() > MAX_FIELDS {
        return bad(ec::TOO_MANY_FIELDS, "fields が多すぎます");
    }
    let mut sp = Spec { fields, threshold: DEFAULT_THRESHOLD, block: Vec::new(), max_pairs: DEFAULT_MAX_PAIRS };
    if let Some(v) = seen.get("threshold") {
        match num(v, 3) {
            Some(t) if t <= 100 => sp.threshold = t as i64,
            _ => return bad(ec::BAD_THRESHOLD, "threshold は 1〜100"),
        }
    }
    if let Some(v) = seen.get("block") {
        for x in v.split(',') {
            let p: Vec<&str> = x.split(':').collect();
            let ok = p.len() == 3;
            let col = if ok { num(p[0], 9) } else { None };
            let kind = if ok { kind_of(p[1]) } else { None };
            let n = if ok { num(p[2], 2) } else { None };
            match (col, kind, n) {
                (Some(c), Some(k), Some(n)) if n <= MAX_BLOCK_LEN => sp.block.push((c as usize, k, n as usize)),
                _ => return bad(ec::BAD_BLOCK, "block は 列:種類:長さ を , でつなぐ"),
            }
        }
        if sp.block.len() > MAX_BLOCKS {
            return bad(ec::TOO_MANY_BLOCKS, "block が多すぎます");
        }
    }
    if let Some(v) = seen.get("max_pairs") {
        match num(v, 8) {
            Some(m) if m <= MAX_PAIRS_LIMIT => sp.max_pairs = m,
            _ => return bad(ec::BAD_MAX_PAIRS, "max_pairs は 1〜10000000"),
        }
    }
    Ok(sp)
}

fn digits(s: &str) -> String {
    s.chars()
        .filter_map(|c| {
            let c = if ('０'..='９').contains(&c) { char::from_u32(c as u32 - 0xFEE0).unwrap_or(c) } else { c };
            if c.is_ascii_digit() {
                Some(c)
            } else {
                None
            }
        })
        .collect()
}

fn nay<T>(r: Result<T, nayose::NayoseError>) -> Result<T, DoitsuError> {
    r.map_err(|e| DoitsuError::new(e.to_string()).inherit(e.error_code()))
}

fn normalize(kind: Kind, v: &str) -> Result<String, DoitsuError> {
    Ok(match kind {
        Kind::Exact => v.to_string(),
        Kind::Company => nay(nayose::normalize_company(v, nayose::STANDARD, nayose::CORP_REMOVE))?,
        Kind::Person => nay(nayose::normalize_person(v, nayose::STANDARD))?,
        Kind::Kana => nay(nayose::normalize_kana(v, nayose::LOOSE))?,
        Kind::Address => nay(nayose::normalize_address(v, nayose::STANDARD))?,
        Kind::Similar => nay(nayose::normalize_text(v, nayose::STANDARD))?,
        Kind::Phone => {
            let mut d = digits(v);
            let t = v.trim_start_matches([' ', '　']);
            if (t.starts_with('+') || t.starts_with('＋')) && d.starts_with("81") {
                d = format!("0{}", &d[2..]);
            }
            d
        }
        Kind::Postal => {
            let d = digits(v);
            if d.len() == 7 {
                d
            } else {
                String::new()
            }
        }
    })
}

/// レーベンシュタイン距離（コードポイント単位）
fn lev(a: &[char], b: &[char]) -> usize {
    let (a, b) = if a.len() < b.len() { (b, a) } else { (a, b) };
    let mut prev: Vec<usize> = (0..=b.len()).collect();
    let mut cur = vec![0usize; b.len() + 1];
    for i in 1..=a.len() {
        cur[0] = i;
        for j in 1..=b.len() {
            let cost = usize::from(a[i - 1] != b[j - 1]);
            cur[j] = (prev[j] + 1).min(cur[j - 1] + 1).min(prev[j - 1] + cost);
        }
        std::mem::swap(&mut prev, &mut cur);
    }
    prev[b.len()]
}

fn similar(a: &str, b: &str) -> i64 {
    let (ca, cb): (Vec<char>, Vec<char>) = (a.chars().collect(), b.chars().collect());
    let n = ca.len().max(cb.len());
    (100 * (n - lev(&ca, &cb)) / n) as i64
}

fn split_digit(s: &str) -> (&str, &str) {
    match s.find(|c: char| c.is_ascii_digit()) {
        Some(i) => (&s[..i], &s[i..]),
        None => (s, ""),
    }
}

fn last4(s: &str) -> &str {
    &s[s.len() - 4..]
}

fn points(kind: Kind, a: &str, b: &str) -> i64 {
    match kind {
        Kind::Exact => {
            if a == b {
                100
            } else {
                0
            }
        }
        Kind::Phone => {
            if a == b {
                100
            } else if a.len() >= 4 && b.len() >= 4 && last4(a) == last4(b) {
                30
            } else {
                0
            }
        }
        Kind::Postal => {
            if a == b {
                100
            } else if a[..3] == b[..3] {
                30
            } else {
                0
            }
        }
        Kind::Address => {
            if a == b {
                return 100;
            }
            let (pa, ta) = split_digit(a);
            let (pb, tb) = split_digit(b);
            if ta == tb {
                similar(a, b)
            } else if pa == pb {
                50
            } else {
                0
            }
        }
        _ => similar(a, b),
    }
}

fn cell(row: &[String], col: usize) -> &str {
    if col <= row.len() {
        &row[col - 1]
    } else {
        ""
    }
}

fn norm_row(row: &[String], fields: &[(usize, Kind, i64)]) -> Result<Vec<String>, DoitsuError> {
    fields.iter().map(|&(c, k, _)| normalize(k, cell(row, c))).collect()
}

fn score(na: &[String], nb: &[String], fields: &[(usize, Kind, i64)]) -> (i64, Vec<Option<i64>>) {
    let (mut total, mut wsum) = (0, 0);
    let mut per = Vec::with_capacity(fields.len());
    for (i, &(_, k, w)) in fields.iter().enumerate() {
        if na[i].is_empty() || nb[i].is_empty() {
            per.push(None);
            continue;
        }
        let p = points(k, &na[i], &nb[i]);
        per.push(Some(p));
        total += p * w;
        wsum += w;
    }
    (if wsum > 0 { total / wsum } else { 0 }, per)
}

fn fmt_per(cols: &[usize], per: &[Option<i64>]) -> String {
    cols.iter()
        .zip(per)
        .map(|(c, p)| match p {
            Some(p) => format!("{}:{}", c, p),
            None => format!("{}:-", c),
        })
        .collect::<Vec<_>>()
        .join(",")
}

/// 2 件の点数。`score` は 0〜100、`fields` は項目ごとの `(列, 点または None)`（None は比べなかった項目）。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PairScore {
    /// 点数（0〜100）
    pub score: i64,
    /// 項目ごとの点（spec の `fields` の順）
    pub fields: Vec<(usize, Option<i64>)>,
}

impl PairScore {
    /// 項目ごとの点を `列:点` を `,` でつないだ文字列にする（比べなかった項目は `列:-`）
    pub fn detail(&self) -> String {
        let cols: Vec<usize> = self.fields.iter().map(|f| f.0).collect();
        let per: Vec<Option<i64>> = self.fields.iter().map(|f| f.1).collect();
        fmt_per(&cols, &per)
    }

    /// `点数|項目ごとの点`
    pub fn to_text(&self) -> String {
        format!("{}|{}", self.score, self.detail())
    }
}

/// 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupRow {
    /// 件番号
    pub index: usize,
    /// まとまりの番号（まとまりの中で最も小さい件番号）
    pub cluster: usize,
    /// 代表の件番号
    pub representative: usize,
    /// 代表との点数
    pub representative_score: i64,
    /// 同じとみなした相手の件番号（無ければ 0）
    pub partner: usize,
    /// その点数
    pub partner_score: i64,
}

impl GroupRow {
    /// 結果の行（文字列の並び）にする
    pub fn to_list(&self) -> Vec<String> {
        vec![
            self.index.to_string(),
            self.cluster.to_string(),
            self.representative.to_string(),
            self.representative_score.to_string(),
            self.partner.to_string(),
            self.partner_score.to_string(),
        ]
    }
}

/// しきい値以上だった組。`a` < `b`（件番号。1 始まり）。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PairRow {
    /// 件番号 A
    pub a: usize,
    /// 件番号 B
    pub b: usize,
    /// 点数
    pub score: i64,
    /// 項目ごとの点（`列:点` を `,` でつないだもの）
    pub detail: String,
}

impl PairRow {
    /// 結果の行（文字列の並び）にする
    pub fn to_list(&self) -> Vec<String> {
        vec![self.a.to_string(), self.b.to_string(), self.score.to_string(), self.detail.clone()]
    }
}

/// 1 件 `a`・`b`（文字列の並び）を `spec`（`fields=列:種類:重み,…`）で比べる。spec が不正なら [`DoitsuError`]。
pub fn score_pair(a: &[String], b: &[String], spec: &str) -> Result<PairScore, DoitsuError> {
    score_pair_body(a, b, spec).map_err(|e| e.look(crate::doitsu::error_codes::LOOK_SCORE_PAIR, &[&a, &b, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn score_pair_body(a: &[String], b: &[String], spec: &str) -> Result<PairScore, DoitsuError> {
    let sp = parse_spec(spec, &["fields"])?;
    let (s, per) = score(&norm_row(a, &sp.fields)?, &norm_row(b, &sp.fields)?, &sp.fields);
    Ok(PairScore { score: s, fields: sp.fields.iter().zip(per).map(|(f, p)| (f.0, p)).collect() })
}

fn block_key(kind: Kind, v: &str, n: usize) -> Result<Option<String>, DoitsuError> {
    let nv = normalize(kind, v)?;
    if nv.is_empty() {
        return Ok(None);
    }
    let cs: Vec<char> = nv.chars().collect();
    Ok(Some(if kind == Kind::Phone {
        cs[cs.len().saturating_sub(n)..].iter().collect()
    } else {
        cs.iter().take(n).collect()
    }))
}

fn candidates(rows: &[Vec<String>], sp: &Spec) -> Result<Vec<(usize, usize)>, DoitsuError> {
    let n = rows.len() as u64;
    let msg = "比べる組の数が max_pairs を超えています";
    if sp.block.is_empty() {
        if n * n.saturating_sub(1) / 2 > sp.max_pairs {
            return bad(ec::TOO_MANY_PAIRS, msg);
        }
        let mut v = Vec::new();
        for i in 0..rows.len() {
            for j in i + 1..rows.len() {
                v.push((i, j));
            }
        }
        return Ok(v);
    }
    let mut pairs: BTreeSet<(usize, usize)> = BTreeSet::new();
    for &(col, kind, ln) in &sp.block {
        let mut buckets: HashMap<String, Vec<usize>> = HashMap::new();
        for (i, r) in rows.iter().enumerate() {
            if let Some(k) = block_key(kind, cell(r, col), ln)? {
                buckets.entry(k).or_default().push(i);
            }
        }
        for idx in buckets.values() {
            for x in 0..idx.len() {
                for y in x + 1..idx.len() {
                    pairs.insert((idx[x], idx[y]));
                    if pairs.len() as u64 > sp.max_pairs {
                        return bad(ec::TOO_MANY_PAIRS, msg);
                    }
                }
            }
        }
    }
    Ok(pairs.into_iter().collect())
}

type Edge = (usize, usize, i64, Vec<Option<i64>>);

type Prepared = (Spec, Vec<Vec<String>>, Vec<Edge>);

fn prepare(rows: &[Vec<String>], spec: &str) -> Result<Prepared, DoitsuError> {
    let sp = parse_spec(spec, &["fields", "threshold", "block", "max_pairs"])?;
    if !rows.is_empty() {
        let w = rows.iter().map(Vec::len).max().unwrap_or(0);
        let over = sp.fields.iter().map(|f| f.0).chain(sp.block.iter().map(|b| b.0)).any(|c| c > w);
        if over {
            return bad(ec::COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
        }
    }
    let norms = rows.iter().map(|r| norm_row(r, &sp.fields)).collect::<Result<Vec<_>, _>>()?;
    let mut edges = Vec::new();
    for (i, j) in candidates(rows, &sp)? {
        let (s, per) = score(&norms[i], &norms[j], &sp.fields);
        if s >= sp.threshold {
            edges.push((i, j, s, per));
        }
    }
    Ok((sp, norms, edges))
}

fn find(parent: &mut [usize], mut x: usize) -> usize {
    while parent[x] != x {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    x
}

/// 表 `rows` の各件をまとまりに束ね、件番号の順に [`GroupRow`] を返す。
pub fn cluster_group(rows: &[Vec<String>], spec: &str) -> Result<Vec<GroupRow>, DoitsuError> {
    cluster_group_body(rows, spec)
        .map_err(|e| e.look(crate::doitsu::error_codes::LOOK_CLUSTER_GROUP, &[&rows, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn cluster_group_body(rows: &[Vec<String>], spec: &str) -> Result<Vec<GroupRow>, DoitsuError> {
    let (sp, norms, edges) = prepare(rows, spec)?;
    let n = rows.len();
    let mut parent: Vec<usize> = (0..n).collect();
    let mut best: Vec<Option<(i64, usize)>> = vec![None; n];
    for (i, j, s, _) in &edges {
        let (ri, rj) = (find(&mut parent, *i), find(&mut parent, *j));
        if ri != rj {
            if ri < rj {
                parent[rj] = ri;
            } else {
                parent[ri] = rj;
            }
        }
        for (a, b) in [(*i, *j), (*j, *i)] {
            let better = match best[a] {
                None => true,
                Some((bs, bb)) => *s > bs || (*s == bs && b < bb),
            };
            if better {
                best[a] = Some((*s, b));
            }
        }
    }
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let rep = find(&mut parent, i);
        let rs = if rep == i { 100 } else { score(&norms[i], &norms[rep], &sp.fields).0 };
        let (partner, partner_score) = match best[i] {
            None => (0, 0),
            Some((s, b)) => (b + 1, s),
        };
        out.push(GroupRow {
            index: i + 1,
            cluster: rep + 1,
            representative: rep + 1,
            representative_score: rs,
            partner,
            partner_score,
        });
    }
    Ok(out)
}

/// 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に [`PairRow`] で返す。
pub fn cluster_pairs(rows: &[Vec<String>], spec: &str) -> Result<Vec<PairRow>, DoitsuError> {
    cluster_pairs_body(rows, spec)
        .map_err(|e| e.look(crate::doitsu::error_codes::LOOK_CLUSTER_PAIRS, &[&rows, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn cluster_pairs_body(rows: &[Vec<String>], spec: &str) -> Result<Vec<PairRow>, DoitsuError> {
    let (sp, _, edges) = prepare(rows, spec)?;
    let cols: Vec<usize> = sp.fields.iter().map(|f| f.0).collect();
    Ok(edges
        .iter()
        .map(|(i, j, s, per)| PairRow { a: i + 1, b: j + 1, score: *s, detail: fmt_per(&cols, per) })
        .collect())
}
