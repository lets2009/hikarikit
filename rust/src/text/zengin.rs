//! 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
//!
//! 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
//! 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
//! `ext` を true にすると EDI 情報などで使える `\`（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
//!
//! - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
//! - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
//! - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
//! - それ以外の文字（漢字・、 。 , & など）は [`TextError`]。位置は [`TextError::index`] で分かる。

use crate::com_error_detail::Look;
use crate::text::error_codes as ec;
use super::error::TextError;
use super::kana;
use std::collections::HashSet;
use std::sync::OnceLock;

const SMALL_FULL: &str = "ァィゥェォッャュョヮヵヶヰヱ";
const LARGE_FULL: &str = "アイウエオツヤユヨワカケイエ";
const SMALL_HALF: &str = "ｧｨｩｪｫｯｬｭｮ";
const LARGE_HALF: &str = "ｱｲｳｴｵﾂﾔﾕﾖ";
const DASHES: &str = "ーｰ-‐‑–—―−";

/// 全銀フォーマット用の半角カナにする
pub fn to_zengin(s: &str, ext: bool) -> Result<String, TextError> {
    to_zengin_body(s, ext).map_err(|e| e.look(crate::text::error_codes::LOOK_ZENGIN_TO_ZENGIN, &[&s, &ext]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_zengin_body(s: &str, ext: bool) -> Result<String, TextError> {
    convert(s, ext, 0)
}

/// 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す
pub fn to_zengin_bytes(s: &str, ext: bool) -> Result<Vec<u8>, TextError> {
    to_zengin_bytes_body(s, ext)
        .map_err(|e| e.look(crate::text::error_codes::LOOK_ZENGIN_TO_ZENGIN_BYTES, &[&s, &ext]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_zengin_bytes_body(s: &str, ext: bool) -> Result<Vec<u8>, TextError> {
    let z = to_zengin(s, ext)?;
    Ok(z.chars()
        .map(|c| {
            let u = c as u32;
            if u < 0x80 {
                u as u8
            } else {
                (u - 0xFF61 + 0xA1) as u8
            }
        })
        .collect())
}

fn index_in(table: &str, c: char) -> Option<usize> {
    table.chars().position(|x| x == c)
}

fn nth_char(table: &str, i: usize) -> char {
    table.chars().nth(i).unwrap_or(' ')
}

fn convert(s: &str, ext: bool, offset: usize) -> Result<String, TextError> {
    let mut out = String::with_capacity(s.len());
    for (idx, ch) in s.chars().enumerate() {
        let mut c = ch as u32;
        if (0xFF01..=0xFF5E).contains(&c) {
            c -= 0xFEE0;
        } else if c == 0x3000 {
            c = u32::from(b' ');
        }
        if (u32::from(b'a')..=u32::from(b'z')).contains(&c) {
            c -= 0x20;
        }
        // c は文字から引き算しただけなので、必ず文字になる
        c = kana::hira_to_kata(char::from_u32(c).unwrap_or(ch)) as u32;
        let cc = char::from_u32(c).unwrap_or(ch);
        if DASHES.contains(cc) {
            out.push('-');
            continue;
        }
        if c == 0x30FB || c == 0xFF65 {
            out.push('.');
            continue;
        }
        if c == u32::from(b'\\') || c == 0xA5 || c == 0xFFE5 {
            if !ext {
                return Err(invalid(offset + idx, c));
            }
            out.push('\\');
            continue;
        }
        if c == 0x300C {
            c = 0xFF62;
        } else if c == 0x300D {
            c = 0xFF63;
        }
        // 全角カナ: 大きい字にしてから半角へ
        let seq: String = if c == 0x30F8 {
            "ｲﾞ".to_string() // ヸ → ｲﾞ
        } else if c == 0x30F9 {
            "ｴﾞ".to_string() // ヹ → ｴﾞ
        } else {
            if let Some(k) = char::from_u32(c).and_then(|x| index_in(SMALL_FULL, x)) {
                c = nth_char(LARGE_FULL, k) as u32;
            }
            match kana::half_kana(c) {
                Some(h) => h,
                None => char::from_u32(c).map(String::from).unwrap_or_default(),
            }
        };
        for mut x in seq.chars() {
            if let Some(k) = index_in(SMALL_HALF, x) {
                x = nth_char(LARGE_HALF, k);
            }
            if !allowed(x, ext) {
                return Err(invalid(offset + idx, c));
            }
            out.push(x);
        }
    }
    Ok(out)
}

fn allowed(x: char, ext: bool) -> bool {
    if x.is_ascii_digit() || x.is_ascii_uppercase() {
        return true;
    }
    if matches!(x, ' ' | '(' | ')' | '-' | '.') {
        return true;
    }
    let u = x as u32;
    if (0xFF66..=0xFF9F).contains(&u) {
        return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ（0xFF70）は呼び出し側が - にしてあるので来ない）
    }
    // \ も呼び出し側が先に処理していて、ここには来ない
    ext && (x == '/' || u == 0xFF62 || u == 0xFF63)
}

fn invalid(index: usize, c: u32) -> TextError {
    let shown = char::from_u32(c).map(String::from).unwrap_or_default();
    TextError::new(
        index,
        format!("全銀フォーマットで使えない文字です: 位置 {} 「{}」", index, shown),
    ).with_code(ec::CHAR_NOT_ZENGIN)
}

// ---- 口座名義の略語 --------------------------------------------------

/// 略語の種類
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Category {
    /// 法人略語（株式会社 → ｶ など）。かっこを付ける
    Corp,
    /// 営業所略語（営業所 → ｴｲ など）。かっこを付ける
    Office,
    /// 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
    Business,
}

/// 略語表の 1 行
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Abbreviation {
    category: Category,
    name: String,
    kana: String,
}

impl Abbreviation {
    /// 種類
    pub fn category(&self) -> Category {
        self.category
    }

    /// 正式名称（漢字）
    pub fn name(&self) -> &str {
        &self.name
    }

    /// 略語（半角カナ）
    pub fn kana(&self) -> &str {
        &self.kana
    }
}

const TABLE: [(char, &str, &str); 64] = [
    ('C', "株式会社", "カ"), ('C', "有限会社", "ユ"), ('C', "合名会社", "メ"), ('C', "合資会社", "シ"),
    ('C', "合同会社", "ド"), ('C', "医療法人", "イ"), ('C', "医療法人社団", "イ"), ('C', "医療法人財団", "イ"),
    ('C', "社会医療法人", "イ"), ('C', "財団法人", "ザイ"), ('C', "一般財団法人", "ザイ"),
    ('C', "公益財団法人", "ザイ"), ('C', "社団法人", "シヤ"), ('C', "一般社団法人", "シヤ"),
    ('C', "公益社団法人", "シヤ"), ('C', "宗教法人", "シユウ"), ('C', "学校法人", "ガク"),
    ('C', "社会福祉法人", "フク"), ('C', "更生保護法人", "ホゴ"), ('C', "相互会社", "ソ"),
    ('C', "特定非営利活動法人", "トクヒ"), ('C', "独立行政法人", "ドク"), ('C', "地方独立行政法人", "チドク"),
    ('C', "中期目標管理法人", "モク"), ('C', "国立研究開発法人", "ケン"), ('C', "行政執行法人", "シツ"),
    ('C', "弁護士法人", "ベン"), ('C', "有限責任中間法人", "チユウ"), ('C', "無限責任中間法人", "チユウ"),
    ('C', "行政書士法人", "ギヨ"), ('C', "司法書士法人", "シホウ"), ('C', "税理士法人", "ゼイ"),
    ('C', "国立大学法人", "ダイ"), ('C', "公立大学法人", "ダイ"), ('C', "農事組合法人", "ノウ"),
    ('C', "管理組合法人", "カンリ"), ('C', "社会保険労務士法人", "ロウム"),
    ('O', "営業所", "エイ"), ('O', "出張所", "シユツ"),
    ('B', "連合会", "レン"), ('B', "共済組合", "キヨウサイ"), ('B', "協同組合", "キヨウクミ"),
    ('B', "生命保険", "セイメイ"), ('B', "海上火災保険", "カイジヨウ"), ('B', "火災海上保険", "カサイ"),
    ('B', "健康保険組合", "ケンポ"), ('B', "国民健康保険組合", "コクホ"),
    ('B', "国民健康保険団体連合会", "コクホレン"), ('B', "社会保険診療報酬支払基金", "シヤホ"),
    ('B', "厚生年金基金", "コウネン"), ('B', "従業員組合", "ジユウクミ"), ('B', "労働組合", "ロウクミ"),
    ('B', "生活協同組合", "セイキヨウ"), ('B', "食糧販売協同組合", "シヨクハンキヨウ"),
    ('B', "国家公務員共済組合連合会", "コクキヨウレン"), ('B', "農業協同組合連合会", "ノウキヨウレン"),
    ('B', "経済農業協同組合連合会", "ケイザイレン"), ('B', "共済農業協同組合連合会", "キヨウサイレン"),
    ('B', "漁業協同組合", "ギヨキヨウ"), ('B', "漁業協同組合連合会", "ギヨレン"),
    ('B', "公共職業安定所", "シヨクアン"), ('B', "社会福祉協議会", "シヤキヨウ"),
    ('B', "特別養護老人ホーム", "トクヨウ"), ('B', "有限責任事業組合", "ユウクミ"),
];

struct Abbreviations {
    /// 表の順
    list: Vec<Abbreviation>,
    /// 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）の、list の位置
    by_length: Vec<usize>,
}

fn abbreviation_table() -> &'static Abbreviations {
    static T: OnceLock<Abbreviations> = OnceLock::new();
    T.get_or_init(|| {
        let list: Vec<Abbreviation> = TABLE
            .iter()
            .map(|&(cat, name, kana)| Abbreviation {
                category: match cat {
                    'C' => Category::Corp,
                    'O' => Category::Office,
                    _ => Category::Business,
                },
                name: name.to_string(),
                kana: convert(kana, false, 0).unwrap_or_default(),
            })
            .collect();
        let mut by_length: Vec<usize> = (0..list.len()).collect();
        by_length.sort_by_key(|&i| std::cmp::Reverse(list[i].name.chars().count()));
        Abbreviations { list, by_length }
    })
}

/// 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）
pub fn abbreviations() -> &'static [Abbreviation] {
    &abbreviation_table().list
}

/// 正式名称（漢字）から略語を探す。無ければ `None`
pub fn find_abbreviation(name: &str) -> Option<&'static Abbreviation> {
    abbreviations().iter().find(|a| a.name == name)
}

fn is_space(c: char) -> bool {
    c == ' ' || c == '　'
}

/// 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
///
/// ```text
/// 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
/// ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
/// ```
///
/// 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
/// 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら [`TextError`]。
/// 漢字の名称（商事 など）が残っていても [`TextError`]（名称部分はカナで渡す）。
pub fn account_name(s: &str, ext: bool) -> Result<String, TextError> {
    account_name_body(s, ext).map_err(|e| e.look(crate::text::error_codes::LOOK_ZENGIN_ACCOUNT_NAME, &[&s, &ext]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn account_name_body(s: &str, ext: bool) -> Result<String, TextError> {
    let cps: Vec<char> = s.chars().collect();
    let mut start = 0;
    let mut end = cps.len();
    while start < end && is_space(cps[start]) {
        start += 1;
    }
    while end > start && is_space(cps[end - 1]) {
        end -= 1;
    }
    let table = abbreviation_table();
    let mut out = String::new();
    let mut used: HashSet<Category> = HashSet::new();
    let mut buf_start = start;
    let mut after_abbrev = false;
    let mut i = start;
    while i < end {
        let hit = table
            .by_length
            .iter()
            .map(|&k| &table.list[k])
            .find(|a| matches_at(&cps, i, end, &a.name));
        let hit = match hit {
            Some(h) => h,
            None => {
                i += 1;
                continue;
            }
        };
        if !used.insert(hit.category) {
            return Err(TextError::new(
                i,
                format!("同じ種類の略語が 2 回あります: 位置 {} 「{}」", i, hit.name),
            ).with_code(ec::DUPLICATE_ABBREVIATION));
        }
        append_text(&mut out, &cps, buf_start, i, after_abbrev, true, ext)?;
        let len = hit.name.chars().count();
        let head = i == start;
        let tail = i + len == end;
        if hit.category == Category::Business {
            out.push_str(&hit.kana);
        } else if head {
            out.push_str(&hit.kana);
            out.push(')');
        } else if tail {
            out.push('(');
            out.push_str(&hit.kana);
        } else {
            out.push('(');
            out.push_str(&hit.kana);
            out.push(')');
        }
        i += len;
        buf_start = i;
        after_abbrev = true;
    }
    append_text(&mut out, &cps, buf_start, end, after_abbrev, false, ext)?;
    Ok(out)
}

fn matches_at(cps: &[char], at: usize, end: usize, word: &str) -> bool {
    let n = word.chars().count();
    at + n <= end && cps[at..at + n].iter().copied().eq(word.chars())
}

/// cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
fn append_text(
    out: &mut String,
    cps: &[char],
    mut from: usize,
    mut to: usize,
    after_abbrev: bool,
    before_abbrev: bool,
    ext: bool,
) -> Result<(), TextError> {
    if after_abbrev {
        while from < to && is_space(cps[from]) {
            from += 1;
        }
    }
    if before_abbrev {
        while to > from && is_space(cps[to - 1]) {
            to -= 1;
        }
    }
    let part: String = cps[from..to].iter().collect();
    out.push_str(&convert(&part, ext, from)?);
    Ok(())
}
