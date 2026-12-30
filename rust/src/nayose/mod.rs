//! 名寄せモジュール: 名寄せ・突合・入金消込の土台になる正規化（ゆれをそろえる）。手順は `説明書_名寄せモジュール.md`。
//!
//! 表（幅・互換・旧字体・法人格・カナ）は `tables.rs` に埋め込んである（`tools/embed_nayose_rust.py` が生成）。
//! 文字は `char`（Unicode の符号位置）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
//! 失敗は [`NayoseError`]（flags が 0〜255 の外、corp_mode が 0〜2 の外）。

pub mod error_codes;
mod error;
mod tables;

pub use error::NayoseError;

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::nayose::error_codes as ec;
use std::collections::{HashMap, HashSet};
use std::sync::OnceLock;

/// 英数字・記号は半角、カナは全角にそろえる
pub const WIDTH: i32 = 1;
/// 囲み文字・単位記号・互換漢字などを分解する
pub const COMPAT: i32 = 2;
/// 旧字体・異体字を標準の字にする
pub const KANJI: i32 = 4;
/// 空白を取り除く
pub const SPACE: i32 = 8;
/// 英字を大文字にそろえる
pub const CASE: i32 = 16;
/// ハイフン・長音・ダッシュの類を 1 種類にそろえる
pub const HYPHEN: i32 = 32;
/// 中黒・読点・括弧などの区切り記号を取り除く
pub const SYMBOL: i32 = 64;
/// カナのゆれを吸収する
pub const KANA_LOOSE: i32 = 128;
/// WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN
pub const STANDARD: i32 = 63;
/// 全部
pub const LOOSE: i32 = 255;

/// corp_mode: 法人格はそのまま
pub const CORP_KEEP: i32 = 0;
/// corp_mode: 法人格を取り除く
pub const CORP_REMOVE: i32 = 1;
/// corp_mode: 法人格を正式名に統一する
pub const CORP_UNIFY: i32 = 2;

/// [`CompanyParts::position`]: 法人格なし
pub const POSITION_NONE: u8 = 0;
/// [`CompanyParts::position`]: 前に付く
pub const POSITION_FRONT: u8 = 1;
/// [`CompanyParts::position`]: 後ろに付く
pub const POSITION_BACK: u8 = 2;

/// 法人格の検出結果
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CompanyParts {
    /// 法人格の種類の番号（0 = なし）
    pub kind: u32,
    /// 位置（0 なし・1 前・2 後）
    pub position: u8,
    /// 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）
    pub body: String,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Place {
    /// 前にも後ろにも付く
    Both,
    /// 前だけ（全銀の `カ)`）
    Front,
    /// 後ろだけ（全銀の `(カ`）
    Back,
}

struct Variant {
    text: Vec<char>,
    id: u32,
    place: Place,
}

struct Data {
    compat: HashMap<char, Vec<char>>,
    wide: HashMap<char, char>,
    narrow: HashMap<char, char>,
    compose: HashMap<(char, char), char>,
    kanji: HashMap<char, char>,
    kana_first: HashMap<char, char>,
    kana_small: HashMap<char, char>,
    kana_voice: HashMap<char, char>,
    variants: Vec<Variant>,
    formal: HashMap<u32, Vec<char>>,
    symbols: HashSet<char>,
    hyphens: HashSet<char>,
    spaces: HashSet<char>,
}

fn hex_list(s: &str) -> Vec<char> {
    s.split(' ')
        .filter(|x| !x.is_empty())
        .map(|x| char::from_u32(u32::from_str_radix(x, 16).expect("表の符号位置")).expect("表の符号位置"))
        .collect()
}

fn lines(chunks: &'static [&'static str]) -> impl Iterator<Item = &'static str> {
    chunks
        .iter()
        .flat_map(|c| c.split('\n'))
        .filter(|l| !l.is_empty())
}

fn wrap(before: Option<char>, mid: &[char], after: Option<char>) -> Vec<char> {
    let mut r = Vec::with_capacity(mid.len() + 2);
    r.extend(before);
    r.extend_from_slice(mid);
    r.extend(after);
    r
}

fn data() -> &'static Data {
    static D: OnceLock<Data> = OnceLock::new();
    D.get_or_init(build)
}

fn build() -> Data {
    let mut d = Data {
        compat: HashMap::new(),
        wide: HashMap::new(),
        narrow: HashMap::new(),
        compose: HashMap::new(),
        kanji: HashMap::new(),
        kana_first: HashMap::new(),
        kana_small: HashMap::new(),
        kana_voice: HashMap::new(),
        variants: Vec::new(),
        formal: HashMap::new(),
        symbols: "・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》".chars().collect(),
        hyphens: [
            '-', '\u{2010}', '\u{2011}', '\u{2012}', '\u{2013}', '\u{2014}', '\u{2015}', '\u{2212}', '\u{FF0D}',
            '\u{30FC}', '\u{FF70}', '\u{2500}', '\u{2501}', '\u{FE58}', '\u{FE63}',
        ]
        .into_iter()
        .collect(),
        spaces: [
            '\t', '\n', '\u{0B}', '\u{0C}', '\r', ' ', '\u{A0}', '\u{1680}', '\u{2028}', '\u{2029}', '\u{202F}',
            '\u{205F}', '\u{3000}',
        ]
        .into_iter()
        .chain('\u{2000}'..='\u{200A}')
        .collect(),
    };
    for line in lines(tables::COMPAT) {
        let f: Vec<&str> = line.split(';').collect();
        let cp = hex_list(f[0])[0];
        let to = hex_list(f[2]);
        match f[1] {
            "wide" => {
                d.wide.insert(cp, to[0]);
            }
            "narrow" => {
                d.narrow.insert(cp, to[0]);
            }
            "compose" => {
                d.compose.insert((to[0], to[1]), cp);
            }
            _ => {
                d.compat.insert(cp, to);
            }
        }
    }
    for line in lines(tables::KANJI) {
        let f: Vec<&str> = line.split(';').collect();
        d.kanji.insert(hex_list(f[0])[0], hex_list(f[1])[0]);
    }
    for line in lines(tables::KANA) {
        let f: Vec<&str> = line.split(';').collect();
        let m = match f[0] {
            "first" => &mut d.kana_first,
            "small" => &mut d.kana_small,
            _ => &mut d.kana_voice,
        };
        m.insert(hex_list(f[1])[0], hex_list(f[2])[0]);
    }
    let mut raw: Vec<(Vec<char>, u32, Place)> = Vec::new();
    for line in lines(tables::CORP) {
        let f: Vec<&str> = line.split(';').collect();
        let id: u32 = f[0].parse().expect("法人格の番号");
        let formal = hex_list(f[1]);
        raw.push((formal.clone(), id, Place::Both));
        d.formal.insert(id, formal);
        if !f[2].is_empty() {
            for sh in f[2].split('|') {
                raw.push((wrap(Some('('), &hex_list(sh), Some(')')), id, Place::Both));
            }
        }
        if !f[3].is_empty() {
            let z = hex_list(f[3]);
            raw.push((wrap(None, &z, Some(')')), id, Place::Front));
            raw.push((wrap(Some('('), &z, None), id, Place::Back));
        }
    }
    // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
    let variants = raw
        .into_iter()
        .map(|(t, id, place)| Variant {
            text: normalize_chars(&d, &t, COMPAT | WIDTH | KANJI),
            id,
            place,
        })
        .collect();
    d.variants = variants;
    d
}

// ------------------------------------------------------------ 部品

fn check_flags(flags: i32) -> Result<(), NayoseError> {
    if (0..=255).contains(&flags) {
        Ok(())
    } else {
        Err(NayoseError::new("flags は 0〜255").with_code(ec::BAD_FLAGS))
    }
}

fn is_kana(c: char) -> bool {
    matches!(c as u32,
        0x3041..=0x3096 | 0x309D..=0x309F | 0x30A1..=0x30FA | 0x30FC..=0x30FF | 0x31F0..=0x31FF | 0xFF66..=0xFF9F)
}

fn is_kanji(c: char) -> bool {
    matches!(c as u32,
        0x3400..=0x4DBF | 0x4E00..=0x9FFF | 0xF900..=0xFAFF | 0x20000..=0x2FA1F | 0x3005)
}

fn is_hira(c: char) -> bool {
    matches!(c as u32, 0x3041..=0x3096 | 0x309D | 0x309E)
}

fn shift(c: char, add: u32) -> char {
    char::from_u32(c as u32 + add).unwrap_or(c)
}

// ------------------------------------------------------------ normalize_text

fn compat(d: &Data, input: &[char]) -> Vec<char> {
    let mut out = Vec::with_capacity(input.len());
    for &c in input {
        match d.compat.get(&c) {
            Some(to) => out.extend_from_slice(to),
            None => out.push(c),
        }
    }
    out
}

fn width(d: &Data, input: &[char]) -> Vec<char> {
    let mut out: Vec<char> = Vec::with_capacity(input.len());
    for &c in input {
        if let Some(&w) = d.wide.get(&c) {
            out.push(w);
            continue;
        }
        let m = match d.narrow.get(&c) {
            Some(&m) => m,
            None => {
                out.push(c);
                continue;
            }
        };
        if c == '\u{FF9E}' || c == '\u{FF9F}' {
            let mark = if c == '\u{FF9E}' { '\u{3099}' } else { '\u{309A}' };
            if let Some(&last) = out.last() {
                if let Some(&comp) = d.compose.get(&(last, mark)) {
                    let n = out.len();
                    out[n - 1] = comp;
                    continue;
                }
            }
        }
        out.push(m);
    }
    out
}

fn kanji(d: &Data, input: &[char]) -> Vec<char> {
    input.iter().map(|c| *d.kanji.get(c).unwrap_or(c)).collect()
}

fn hyphen(d: &Data, input: &[char]) -> Vec<char> {
    let mut out: Vec<char> = Vec::with_capacity(input.len());
    for &c in input {
        if d.hyphens.contains(&c) {
            let after_kana = out.last().is_some_and(|&p| is_kana(p));
            out.push(if after_kana { '\u{30FC}' } else { '-' });
        } else {
            out.push(c);
        }
    }
    out
}

fn loose_one(d: &Data, c: char) -> char {
    let hira = is_hira(c);
    let mut c = if hira { shift(c, 0x60) } else { c };
    for m in [&d.kana_first, &d.kana_small, &d.kana_voice] {
        if let Some(&v) = m.get(&c) {
            c = v;
        }
    }
    if hira {
        char::from_u32(c as u32 - 0x60).unwrap_or(c)
    } else {
        c
    }
}

fn loose(d: &Data, input: &[char]) -> Vec<char> {
    input
        .iter()
        .filter(|&&c| c != '\u{30FC}' && !('\u{3099}'..='\u{309C}').contains(&c))
        .map(|&c| loose_one(d, c))
        .collect()
}

fn upper(input: &[char]) -> Vec<char> {
    input
        .iter()
        .map(|&c| match c {
            'a'..='z' | '\u{FF41}'..='\u{FF5A}' => char::from_u32(c as u32 - 0x20).unwrap_or(c),
            _ => c,
        })
        .collect()
}

fn remove(input: &[char], set: &HashSet<char>) -> Vec<char> {
    input.iter().copied().filter(|c| !set.contains(c)).collect()
}

fn normalize_chars(d: &Data, input: &[char], flags: i32) -> Vec<char> {
    let mut cps = input.to_vec();
    if flags & COMPAT != 0 {
        cps = compat(d, &cps);
    }
    if flags & WIDTH != 0 {
        cps = width(d, &cps);
    }
    if flags & KANJI != 0 {
        cps = kanji(d, &cps);
    }
    if flags & HYPHEN != 0 {
        cps = hyphen(d, &cps);
    }
    if flags & KANA_LOOSE != 0 {
        cps = loose(d, &cps);
    }
    if flags & SYMBOL != 0 {
        cps = remove(&cps, &d.symbols);
    }
    if flags & SPACE != 0 {
        cps = remove(&cps, &d.spaces);
    }
    if flags & CASE != 0 {
        cps = upper(&cps);
    }
    cps
}

fn chars(s: &str) -> Vec<char> {
    s.chars().collect()
}

fn string(cs: &[char]) -> String {
    cs.iter().collect()
}

/// 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
///
/// flags が 0〜255 でないときは [`NayoseError`]。
pub fn normalize_text(s: &str, flags: i32) -> Result<String, NayoseError> {
    normalize_text_body(s, flags)
        .map_err(|e| e.look(crate::nayose::error_codes::LOOK_NAYOSE_NORMALIZE_TEXT, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_text_body(s: &str, flags: i32) -> Result<String, NayoseError> {
    check_flags(flags)?;
    Ok(string(&normalize_chars(data(), &chars(s), flags)))
}

/// 旧字体・異体字を標準の字に置き換えるだけ
pub fn standard_kanji(s: &str) -> String {
    string(&kanji(data(), &chars(s)))
}

fn trim<'a>(d: &Data, input: &'a [char]) -> &'a [char] {
    let mut a = 0;
    let mut b = input.len();
    while a < b && d.spaces.contains(&input[a]) {
        a += 1;
    }
    while b > a && d.spaces.contains(&input[b - 1]) {
        b -= 1;
    }
    &input[a..b]
}

// ------------------------------------------------------------ 会社・法人

/// 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。
pub fn company_parts(s: &str) -> CompanyParts {
    let d = data();
    let norm = normalize_chars(d, &chars(s), COMPAT | WIDTH | KANJI);
    let t = trim(d, &norm);
    let best = |front: bool| -> Option<(usize, u32)> {
        // いちばん長いもの。同じ長さなら番号が小さいほう（並びの順には依らない）
        d.variants
            .iter()
            .filter(|v| {
                let ok_place = if front {
                    v.place != Place::Back
                } else {
                    v.place != Place::Front
                };
                let hit = if front {
                    t.starts_with(&v.text)
                } else {
                    t.ends_with(&v.text)
                };
                ok_place && hit
            })
            .map(|v| (v.text.len(), v.id))
            .max_by(|a, b| a.0.cmp(&b.0).then(b.1.cmp(&a.1)))
    };
    if let Some((len, id)) = best(true) {
        return CompanyParts {
            kind: id,
            position: POSITION_FRONT,
            body: string(trim(d, &t[len..])),
        };
    }
    if let Some((len, id)) = best(false) {
        return CompanyParts {
            kind: id,
            position: POSITION_BACK,
            body: string(trim(d, &t[..t.len() - len])),
        };
    }
    CompanyParts {
        kind: 0,
        position: POSITION_NONE,
        body: string(t),
    }
}

/// 会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
/// （flags に含まれていなくても本体に反映される）。
///
/// corp_mode: 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）。
/// flags・corp_mode が範囲外のときは [`NayoseError`]。
pub fn normalize_company(s: &str, flags: i32, corp_mode: i32) -> Result<String, NayoseError> {
    normalize_company_body(s, flags, corp_mode)
        .map_err(|e| e.look(crate::nayose::error_codes::LOOK_NAYOSE_NORMALIZE_COMPANY, &[&s, &flags, &corp_mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_company_body(s: &str, flags: i32, corp_mode: i32) -> Result<String, NayoseError> {
    check_flags(flags)?;
    if !(0..=2).contains(&corp_mode) {
        return Err(NayoseError::new("corp_mode は 0〜2").with_code(com::BAD_ENUM));
    }
    if corp_mode == CORP_KEEP {
        return normalize_text(s, flags);
    }
    let p = company_parts(s);
    let mut body = p.body;
    if corp_mode == CORP_UNIFY && p.kind != 0 {
        let formal = string(&data().formal[&p.kind]);
        body = if p.position == POSITION_FRONT {
            formal + &body
        } else {
            body + &formal
        };
    }
    normalize_text(&body, flags)
}

// ------------------------------------------------------------ 個人・カナ・住所

/// 個人の氏名のそろえ。前後の空白を取り除いてから [`normalize_text`]。
pub fn normalize_person(s: &str, flags: i32) -> Result<String, NayoseError> {
    normalize_person_body(s, flags)
        .map_err(|e| e.look(crate::nayose::error_codes::LOOK_NAYOSE_NORMALIZE_PERSON, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_person_body(s: &str, flags: i32) -> Result<String, NayoseError> {
    check_flags(flags)?;
    let d = data();
    let cs = chars(s);
    Ok(string(&normalize_chars(d, trim(d, &cs), flags)))
}

/// 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて [`normalize_text`]。
pub fn normalize_kana(s: &str, flags: i32) -> Result<String, NayoseError> {
    normalize_kana_body(s, flags)
        .map_err(|e| e.look(crate::nayose::error_codes::LOOK_NAYOSE_NORMALIZE_KANA, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_kana_body(s: &str, flags: i32) -> Result<String, NayoseError> {
    check_flags(flags)?;
    let cs: Vec<char> = s
        .chars()
        .map(|c| if is_hira(c) { shift(c, 0x60) } else { c })
        .collect();
    Ok(string(&normalize_chars(data(), &cs, flags | WIDTH)))
}

const KNUM: &str = "〇一二三四五六七八九十百千";

fn is_knum(c: char) -> bool {
    KNUM.contains(c)
}

fn is_digit(c: char) -> bool {
    c.is_ascii_digit()
}

fn is_no(c: char) -> bool {
    matches!(c, 'の' | 'ノ' | '之')
}

fn has(t: &[char], i: usize, lit: &str) -> bool {
    let l = chars(lit);
    t.len() >= i + l.len() && t[i..i + l.len()] == l[..]
}

fn kdigit(c: char) -> u32 {
    "〇一二三四五六七八九".chars().position(|x| x == c).unwrap_or(0) as u32
}

fn kunit(c: char) -> u32 {
    match c {
        '十' => 10,
        '百' => 100,
        '千' => 1000,
        _ => 0,
    }
}

/// 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ None。
fn kanji_number(t: &[char]) -> Option<String> {
    if !t.iter().any(|&c| kunit(c) != 0) {
        return Some(t.iter().map(|&c| kdigit(c).to_string()).collect());
    }
    let mut total = 0;
    let mut cur: Option<u32> = None;
    let mut last = 10000;
    for &c in t {
        let u = kunit(c);
        if u == 0 {
            if cur.is_some() {
                return None;
            }
            cur = Some(kdigit(c));
        } else {
            if u >= last {
                return None;
            }
            total += cur.unwrap_or(1) * u;
            cur = None;
            last = u;
        }
    }
    if let Some(c) = cur {
        total += c;
    }
    Some(total.to_string())
}

fn after_hyphen(out: &[char]) -> bool {
    let mut k = out.len();
    while k > 0 && is_digit(out[k - 1]) {
        k -= 1;
    }
    k > 0 && out[k - 1] == '-'
}

fn address_rules(t: &[char]) -> Vec<char> {
    // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
    let mut out: Vec<char> = Vec::with_capacity(t.len());
    let mut i = 0;
    while i < t.len() {
        if !is_knum(t[i]) {
            out.push(t[i]);
            i += 1;
            continue;
        }
        let mut j = i;
        while j < t.len() && is_knum(t[j]) {
            j += 1;
        }
        let n = out.len();
        let after_no = n >= 2
            && is_no(out[n - 1])
            && (out[n - 2] == '番'
                || (n >= 3 && out[n - 3] == '丁' && out[n - 2] == '目')
                || (n >= 3 && out[n - 3] == '番' && out[n - 2] == '地'));
        let conv = if after_no || has(t, j, "丁目") || has(t, j, "番地") || has(t, j, "号") || has(t, j, "階") {
            kanji_number(&t[i..j])
        } else if has(t, j, "番") && !(j - i == 1 && t[i] == '十') {
            if j + 1 < t.len() && (is_digit(t[j + 1]) || is_knum(t[j + 1])) {
                kanji_number(&t[i..j])
            } else {
                None
            }
        } else {
            None
        };
        match conv {
            Some(s) => out.extend(s.chars()),
            None => out.extend_from_slice(&t[i..j]),
        }
        i = j;
    }
    let t = out;
    // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
    let mut out: Vec<char> = Vec::with_capacity(t.len());
    let mut i = 0;
    while i < t.len() {
        let c = t[i];
        if i > 0 && is_digit(t[i - 1]) {
            let unit = if has(&t, i, "丁目") || has(&t, i, "番地") {
                Some(2)
            } else if has(&t, i, "番") {
                Some(1)
            } else {
                None
            };
            if let Some(len) = unit {
                let k = i + len;
                if k < t.len() && is_digit(t[k]) {
                    out.push('-');
                    i = k;
                    continue;
                }
                if k + 1 < t.len() && is_no(t[k]) && is_digit(t[k + 1]) {
                    out.push('-');
                    i = k + 1;
                    continue;
                }
            }
            if is_no(c) && i + 1 < t.len() && is_digit(t[i + 1]) {
                out.push('-');
                i += 1;
                continue;
            }
            if c == '号' && (i + 1 == t.len() || (t[i + 1] != '室' && after_hyphen(&out))) {
                i += 1;
                continue;
            }
        }
        out.push(c);
        i += 1;
    }
    let t = out;
    // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
    let mut out: Vec<char> = Vec::with_capacity(t.len());
    for i in 0..t.len() {
        let c = t[i];
        let prev_k = i > 0 && is_kanji(t[i - 1]);
        let next_k = i + 1 < t.len() && is_kanji(t[i + 1]);
        out.push(if c == 'ヶ' || c == 'ゖ' || (c == 'が' && prev_k && next_k) {
            'ケ'
        } else if is_no(c) && prev_k && next_k {
            'ノ'
        } else {
            c
        });
    }
    out
}

/// 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて [`normalize_text`] し、漢数字・丁目番地号・ヶ・ノ をそろえる。
pub fn normalize_address(s: &str, flags: i32) -> Result<String, NayoseError> {
    normalize_address_body(s, flags)
        .map_err(|e| e.look(crate::nayose::error_codes::LOOK_NAYOSE_NORMALIZE_ADDRESS, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_address_body(s: &str, flags: i32) -> Result<String, NayoseError> {
    check_flags(flags)?;
    let t = normalize_chars(data(), &chars(s), flags | WIDTH | COMPAT | HYPHEN);
    Ok(string(&address_rules(&t)))
}
