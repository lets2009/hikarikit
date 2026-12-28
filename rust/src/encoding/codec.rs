//! 1 バイト・2 バイト＋シフトの表で変換する共通の部品（EBCDIC と利用者の変換表で共通）。内部。

use crate::com_error_codes as com;
use crate::encoding::error_codes as ec;
use super::*;
use std::collections::{HashMap, HashSet};
use std::sync::{Arc, Mutex, OnceLock};

const SUB_CHAR: u8 = 0x3F; // 「代わりの文字」（?）
const MAX_TABLE: usize = 100_000; // 利用者の変換表の項目数の上限

/// 表の 1 行（バイト列のコード・文字の並び・印）。印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ
#[derive(Clone, Debug)]
pub struct Entry {
    pub code: i64,
    pub cps: Vec<u32>,
    pub flag: i64,
}

#[derive(Clone, Copy)]
struct EncVal {
    code: i64,
    flag: i64,
}

/// 1 バイト・2 バイト＋シフトの表で変換する。so・si は -1 ならシフトなし
pub struct Codec {
    so: i64,
    si: i64,
    stateful: bool,
    sdec: HashMap<i64, Vec<u32>>,
    senc: HashMap<Vec<u32>, EncVal>,
    ddec: HashMap<i64, Vec<u32>>,
    denc: HashMap<Vec<u32>, EncVal>,
    maxseq: usize,
    leads: HashSet<i64>,
}

fn put(enc: &mut HashMap<Vec<u32>, EncVal>, cps: &[u32], code: i64, flag: i64) {
    let k = cps.to_vec();
    match enc.get(&k) {
        Some(old) if !((flag == 0 && old.flag != 0) || (flag == old.flag && code < old.code)) => {}
        _ => {
            enc.insert(k, EncVal { code, flag });
        }
    }
}

fn to_char(c: u32) -> char {
    char::from_u32(c).unwrap_or('\u{FFFD}')
}

impl Codec {
    pub fn new(sentries: &[Entry], dentries: &[Entry], so: i64, si: i64) -> Codec {
        let mut c = Codec {
            so,
            si,
            stateful: so >= 0,
            sdec: HashMap::new(),
            senc: HashMap::new(),
            ddec: HashMap::new(),
            denc: HashMap::new(),
            maxseq: 1,
            leads: HashSet::new(),
        };
        for e in sentries {
            if e.flag == 0 || e.flag == 3 {
                c.sdec.entry(e.code).or_insert_with(|| e.cps.clone());
            }
            if e.flag == 0 || e.flag == 1 {
                put(&mut c.senc, &e.cps, e.code, e.flag);
            }
        }
        for e in dentries {
            if e.flag == 0 || e.flag == 3 {
                c.ddec.entry(e.code).or_insert_with(|| e.cps.clone());
            }
            if e.flag == 0 || e.flag == 1 {
                put(&mut c.denc, &e.cps, e.code, e.flag);
            }
        }
        for m in [&c.senc, &c.denc] {
            for k in m.keys() {
                if k.len() > c.maxseq {
                    c.maxseq = k.len();
                }
            }
        }
        c.leads = c.ddec.keys().map(|&code| code >> 8).collect();
        c
    }

    /// s[i..] の先頭から変換できる最長の並び → (長さ, 'S'|'D', コード)。無ければ None
    pub fn find(&self, s: &[char], i: usize) -> Option<(usize, char, i64)> {
        let lens: &[usize] = if self.maxseq >= 2 { &[2, 1] } else { &[1] };
        for &length in lens {
            if i + length <= s.len() {
                let k: Vec<u32> = s[i..i + length].iter().map(|&c| c as u32).collect();
                if let Some(v) = self.senc.get(&k) {
                    return Some((length, 'S', v.code));
                }
                if let Some(v) = self.denc.get(&k) {
                    return Some((length, 'D', v.code));
                }
            }
        }
        None
    }

    /// on_error 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす
    pub fn encode(&self, s: &[char], on_error: i64) -> Res<Vec<u8>> {
        let mut out = Vec::new();
        let mut shifted = false;
        let mut i = 0;
        while i < s.len() {
            let (length, kind, code) = match self.find(s, i) {
                Some(t) => t,
                None => {
                    if on_error == 0 {
                        return Err(bad_at(ec::CHAR_NOT_CONVERTIBLE, i));
                    }
                    if on_error == 1 {
                        if shifted {
                            out.push(self.si as u8);
                            shifted = false;
                        }
                        out.push(SUB_CHAR);
                    }
                    i += 1;
                    continue;
                }
            };
            if kind == 'S' {
                if shifted {
                    out.push(self.si as u8);
                    shifted = false;
                }
                out.push(code as u8);
            } else {
                if self.stateful && !shifted {
                    out.push(self.so as u8);
                    shifted = true;
                }
                out.push((code >> 8) as u8);
                out.push((code & 0xFF) as u8);
            }
            i += length;
        }
        if shifted {
            out.push(self.si as u8);
        }
        Ok(out)
    }

    /// on_error 0 エラー・1 U+FFFD・2 読み飛ばす
    pub fn decode(&self, d: &[u8], on_error: i64) -> Res<String> {
        let mut out = String::new();
        let mut shifted = false;
        let n = d.len();
        let mut i = 0;
        // 読めないバイト: 使うバイト数を返す
        let bad = |out: &mut String, pos: usize, length: usize| -> Res<usize> {
            if on_error == 0 {
                return Err(bad_at(ec::BAD_BYTES, pos));
            }
            if on_error == 1 {
                out.push('\u{FFFD}');
            }
            Ok(length)
        };
        while i < n {
            let b = d[i] as i64;
            if self.stateful {
                if !shifted && b == self.so {
                    shifted = true;
                    i += 1;
                    continue;
                }
                if b == self.si {
                    shifted = false;
                    i += 1;
                    continue;
                }
            }
            let in_s = self.sdec.contains_key(&b);
            if shifted || (!self.stateful && self.leads.contains(&b) && !in_s) {
                if i + 1 >= n {
                    i += bad(&mut out, i, 1)?;
                    continue;
                }
                match self.ddec.get(&(b << 8 | d[i + 1] as i64)) {
                    None => i += bad(&mut out, i, 2)?,
                    Some(cps) => {
                        out.extend(cps.iter().map(|&c| to_char(c)));
                        i += 2;
                    }
                }
                continue;
            }
            match self.sdec.get(&b) {
                None => i += bad(&mut out, i, 1)?,
                Some(cps) => {
                    out.extend(cps.iter().map(|&c| to_char(c)));
                    i += 1;
                }
            }
        }
        if shifted && on_error == 0 {
            return Err(bad_at(ec::BAD_BYTES, n));
        }
        Ok(out)
    }
}

// ---------------------------------------------------------------- EBCDIC の表（tables.rs）

fn parse_cps(tok: &str) -> Vec<u32> {
    tok.split('+').map(|x| u32::from_str_radix(x, 16).unwrap_or(0)).collect()
}

#[derive(Clone)]
struct DbItem {
    cps: Vec<u32>,
    flag: i64,
}

#[derive(Default)]
struct DbTable {
    order: Vec<i64>, // コードの出現順（辞書の挿入順）
    m: HashMap<i64, Vec<DbItem>>,
}

impl DbTable {
    fn set(&mut self, code: i64, items: Vec<DbItem>) {
        if !self.m.contains_key(&code) {
            self.order.push(code);
        }
        self.m.insert(code, items);
    }

    fn del(&mut self, code: i64) {
        if self.m.remove(&code).is_some() {
            if let Some(i) = self.order.iter().position(|&c| c == code) {
                self.order.remove(i);
            }
        }
    }
}

struct EbcdicData {
    sb: HashMap<i64, Vec<Entry>>,
    db: HashMap<i64, DbTable>,
    cc: HashMap<i64, HashMap<String, String>>,
}

fn hex(s: &str) -> i64 {
    i64::from_str_radix(s, 16).unwrap_or(0)
}

fn build_ebcdic() -> EbcdicData {
    let mut d = EbcdicData {
        sb: HashMap::new(),
        db: HashMap::new(),
        cc: HashMap::new(),
    };
    let mut cur_kind = String::new();
    let mut cur_num: i64 = 0;
    let mut delta_seen: HashSet<i64> = HashSet::new();
    for line in super::tables::EBCDIC_TEXT.split('\n') {
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if line.starts_with('[') {
            let end = line.find(']').unwrap_or(line.len());
            let head: Vec<&str> = line[1..end].split_whitespace().collect();
            let rest: Vec<&str> = line[(end + 1).min(line.len())..].split_whitespace().collect();
            cur_kind = head[0].to_string();
            cur_num = head[1].parse().unwrap_or(0);
            match cur_kind.as_str() {
                "sbcs" => {
                    d.sb.insert(cur_num, Vec::new());
                }
                "dbcs" => {
                    if cur_num == 930 {
                        d.db.insert(930, DbTable::default());
                    } else {
                        let mut t = DbTable::default();
                        if let Some(base) = d.db.get(&930) {
                            for &code in &base.order {
                                t.set(code, base.m[&code].clone());
                            }
                        }
                        d.db.insert(1390, t);
                        delta_seen = HashSet::new();
                    }
                }
                _ => {
                    let mut spec = HashMap::new();
                    for x in rest {
                        if let Some((k, v)) = x.split_once('=') {
                            spec.insert(k.to_string(), v.to_string());
                        }
                    }
                    d.cc.insert(cur_num, spec);
                }
            }
            continue;
        }
        let f: Vec<&str> = line.split_whitespace().collect();
        if cur_kind == "sbcs" {
            let a = hex(f[0]);
            let fl: i64 = f[2].parse().unwrap_or(0);
            d.sb.entry(cur_num).or_default().push(Entry {
                code: a,
                cps: parse_cps(f[1]),
                flag: fl,
            });
            continue;
        }
        let t = match d.db.get_mut(&cur_num) {
            Some(t) => t,
            None => continue,
        };
        if let Some(v) = line.strip_prefix('-') {
            t.del(hex(v));
            continue;
        }
        let a = hex(f[0]);
        let cps = parse_cps(f[1]);
        let n: i64 = f[2].parse().unwrap_or(0);
        let fl: i64 = f[3].parse().unwrap_or(0);
        for k in 0..n {
            let c = a + k;
            if cur_num == 1390 && delta_seen.insert(c) {
                t.set(c, Vec::new());
            }
            let shifted: Vec<u32> = cps.iter().map(|&x| x + k as u32).collect();
            if !t.m.contains_key(&c) {
                t.order.push(c);
            }
            t.m.entry(c).or_default().push(DbItem { cps: shifted, flag: fl });
        }
    }
    d
}

static EBCDIC: OnceLock<EbcdicData> = OnceLock::new();
static CODECS: OnceLock<Mutex<HashMap<i64, Arc<Codec>>>> = OnceLock::new();

const CCSIDS: [i64; 6] = [37, 290, 930, 939, 1390, 1399];

/// CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む
pub fn ebcdic_codec(ccsid: i64) -> Res<Arc<Codec>> {
    if !CCSIDS.contains(&ccsid) {
        return Err(invalid("CCSID が不正です").with_code(com::BAD_ENUM));
    }
    let map = CODECS.get_or_init(|| Mutex::new(HashMap::new()));
    let mut guard = map.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(c) = guard.get(&ccsid) {
        return Ok(c.clone());
    }
    let data = EBCDIC.get_or_init(build_ebcdic);
    let empty = HashMap::new();
    let spec = data.cc.get(&ccsid).unwrap_or(&empty);
    let sb_n: i64 = spec.get("sbcs").and_then(|s| s.parse().ok()).unwrap_or(0);
    let mut dent = Vec::new();
    let (mut so, mut si) = (-1, -1);
    if spec.get("dbcs").map(|s| s.as_str()) != Some("-") {
        let dn: i64 = spec.get("dbcs").and_then(|s| s.parse().ok()).unwrap_or(0);
        if let Some(t) = data.db.get(&dn) {
            for code in &t.order {
                for it in &t.m[code] {
                    dent.push(Entry {
                        code: *code,
                        cps: it.cps.clone(),
                        flag: it.flag,
                    });
                }
            }
        }
        so = 0x0E;
        si = 0x0F;
    }
    let sent: &[Entry] = data.sb.get(&sb_n).map(|v| v.as_slice()).unwrap_or(&[]);
    let c = Arc::new(Codec::new(sent, &dent, so, si));
    guard.insert(ccsid, c.clone());
    Ok(c)
}

// ---------------------------------------------------------------- 利用者の表

const HEX_DIGITS: &str = "0123456789abcdefABCDEF";

fn hex_tok(tok: &str, n: usize) -> Option<i64> {
    if tok.len() != n || !tok.bytes().all(|b| HEX_DIGITS.as_bytes().contains(&b)) {
        return None;
    }
    i64::from_str_radix(tok, 16).ok()
}

static CUSTOM_CACHE: OnceLock<Mutex<HashMap<String, Arc<Codec>>>> = OnceLock::new();

/// 利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）
pub fn parse_custom(table: &str) -> Res<Arc<Codec>> {
    let cache = CUSTOM_CACHE.get_or_init(|| Mutex::new(HashMap::new()));
    if let Some(c) = cache.lock().unwrap_or_else(|e| e.into_inner()).get(table) {
        return Ok(c.clone());
    }
    let c = Arc::new(parse_custom_uncached(table)?);
    let mut g = cache.lock().unwrap_or_else(|e| e.into_inner());
    if g.len() > 16 {
        g.clear();
    }
    g.insert(table.to_string(), c.clone());
    Ok(c)
}

/// 書き方: so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1。
/// s: は 1 バイト・d: は 2 バイト。|1 は Unicode→バイトだけ、|3 はバイト→Unicode だけ（省略は往復）。誤りは !INVALID@table:何番目（1 始まり）
fn parse_custom_uncached(table: &str) -> Res<Codec> {
    let items: Vec<&str> = if table.is_empty() { Vec::new() } else { table.split(';').collect() };
    if items.len() > MAX_TABLE {
        return Err(crate::bizcore::range_msg("変換表の項目が多すぎます").with_code(ec::TABLE_TOO_LARGE));
    }
    let (mut so, mut si) = (-1i64, -1i64);
    let (mut sent, mut dent): (Vec<Entry>, Vec<Entry>) = (Vec::new(), Vec::new());
    let (mut seen_s, mut seen_d): (HashSet<i64>, HashSet<i64>) = (HashSet::new(), HashSet::new());
    for (n, item) in items.iter().enumerate() {
        let where_ = format!("table:{}", n + 1);
        let bad = || invalid_w(&where_, "").with_code(ec::BAD_CONVERSION_TABLE);
        if item.starts_with("so=") || item.starts_with("si=") {
            let v = hex_tok(&item[3..], 2).ok_or_else(bad)?;
            if item.starts_with("so") {
                if so >= 0 {
                    return Err(bad());
                }
                so = v;
            } else {
                if si >= 0 {
                    return Err(bad());
                }
                si = v;
            }
            continue;
        }
        let ir: Vec<char> = item.chars().take(3).collect();
        if ir.len() < 3 || ir[1] != ':' || (ir[0] != 's' && ir[0] != 'd') || !item.contains('=') {
            return Err(bad());
        }
        let kind = ir[0];
        let rest = &item[2..];
        let eq = rest.find('=').ok_or_else(bad)?;
        let (left, mut right) = (&rest[..eq], &rest[eq + 1..]);
        let mut flag = 0i64;
        if let Some(i) = right.find('|') {
            let fl = &right[i + 1..];
            right = &right[..i];
            if fl != "0" && fl != "1" && fl != "3" {
                return Err(bad());
            }
            flag = fl.parse().unwrap_or(0);
        }
        let w = if kind == 'd' { 4 } else { 2 };
        let code = hex_tok(left, w).ok_or_else(bad)?;
        let body = right.strip_prefix("U+").ok_or_else(bad)?;
        let mut cps = Vec::new();
        for h in body.split('+') {
            let mut v = None;
            if h.len() >= 4 && h.len() <= 6 {
                v = hex_tok(h, h.len());
            }
            match v {
                Some(v) if v <= 0x10FFFF && !(0xD800..=0xDFFF).contains(&v) => cps.push(v as u32),
                _ => return Err(bad()),
            }
        }
        if cps.len() > 2 {
            return Err(bad());
        }
        let seen = if kind == 'd' { &mut seen_d } else { &mut seen_s };
        if flag == 0 || flag == 3 {
            if seen.contains(&code) {
                return Err(bad());
            }
            seen.insert(code);
        }
        let e = Entry { code, cps, flag };
        if kind == 's' {
            sent.push(e);
        } else {
            dent.push(e);
        }
    }
    if (so < 0) != (si < 0) || (so >= 0 && so == si) {
        return Err(invalid_w("table:so", "").with_code(ec::BAD_CONVERSION_TABLE));
    }
    let sbytes: HashSet<i64> = sent.iter().map(|e| e.code).collect();
    if so >= 0 && (sbytes.contains(&so) || sbytes.contains(&si)) {
        return Err(invalid_w("table:so", "").with_code(ec::BAD_CONVERSION_TABLE));
    }
    if so < 0 && dent.iter().any(|e| sbytes.contains(&(e.code >> 8))) {
        return Err(invalid_w("table:lead", "").with_code(ec::BAD_CONVERSION_TABLE));
    }
    Ok(Codec::new(&sent, &dent, so, si))
}
