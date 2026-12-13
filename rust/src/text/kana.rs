//! 全角⇔半角、ひらがな⇔カタカナの変換。
//!
//! どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。

/// 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
pub const ALNUM: u32 = 1;
/// 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）
pub const SYMBOL: u32 = 2;
/// 空白（全角空白 U+3000 ⇔ 半角空白）
pub const SPACE: u32 = 4;
/// カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
pub const KANA: u32 = 8;
/// 全部
pub const ALL: u32 = ALNUM | SYMBOL | SPACE | KANA;

/// U+FF61〜U+FF9D の半角カナに対応する全角の文字
const FULL_OF_HALF: &str =
    "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン";
const HALF_DAKUTEN: char = 'ﾞ';
const HALF_HANDAKUTEN: char = 'ﾟ';

fn full_of_half_at(i: usize) -> Option<char> {
    FULL_OF_HALF.chars().nth(i)
}

/// 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ `None`
fn half_of(full: u32) -> Option<char> {
    let c = char::from_u32(full)?;
    let i = FULL_OF_HALF.chars().position(|x| x == c)?;
    char::from_u32(0xFF61 + i as u32)
}

fn half_str(full: u32, mark: char) -> Option<String> {
    let mut s = String::new();
    s.push(half_of(full)?);
    s.push(mark);
    Some(s)
}

/// 全角カナを半角にする。濁点つきは 2 文字。変換できなければ `None`
pub(crate) fn half_kana(c: u32) -> Option<String> {
    if let Some(h) = half_of(c) {
        return Some(h.to_string());
    }
    match c {
        0x30F4 => return Some("ｳﾞ".to_string()), // ヴ → ｳﾞ
        0x30F7 => return Some("ﾜﾞ".to_string()), // ヷ → ﾜﾞ
        0x30FA => return Some("ｦﾞ".to_string()), // ヺ → ｦﾞ
        0x309B | 0x3099 => return Some(HALF_DAKUTEN.to_string()), // ゛・結合用の濁点
        0x309C | 0x309A => return Some(HALF_HANDAKUTEN.to_string()), // ゜・結合用の半濁点
        _ => {}
    }
    // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
    if (0x30AC..=0x30C9).contains(&c) && is_voiced_ka(c) { // 半角表の更新に備えた守り
        return half_str(c - 1, HALF_DAKUTEN);
    }
    if (0x30CF..=0x30DD).contains(&c) {
        let k = (c - 0x30CF) % 3;
        let base = c - k;
        if k == 1 {
            return half_str(base, HALF_DAKUTEN);
        }
        if k == 2 {
            return half_str(base, HALF_HANDAKUTEN);
        }
    }
    None
}

/// カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
fn is_voiced_ka(c: u32) -> bool {
    // カ(30AB) ガ(30AC) キ ギ … チ(30C1) ヂ(30C2) ッ(30C3) ツ(30C4) ヅ(30C5) テ デ(30C7) ト(30C8) ド(30C9)
    if c <= 0x30C2 {
        return (c - 0x30AB) % 2 == 1;
    }
    c == 0x30C5 || c == 0x30C7 || c == 0x30C9
}

/// 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ `None`
fn combine(half: char, mark: char) -> Option<char> {
    let h = half as u32;
    // half は 0xFF61 以上（呼び出し側が範囲を絞っている）
    let full = full_of_half_at((h - 0xFF61) as usize)? as u32;
    let r = if mark == HALF_DAKUTEN {
        if full == 0x30A6 {
            0x30F4 // ウ → ヴ
        } else if full == 0x30EF {
            0x30F7 // ワ → ヷ
        } else if full == 0x30F2 {
            0x30FA // ヲ → ヺ
        } else if ((0x30AB..=0x30C1).contains(&full) && (full - 0x30AB) & 1 == 0)
            || full == 0x30C4
            || full == 0x30C6
            || full == 0x30C8
            || ((0x30CF..=0x30DB).contains(&full) && matches!((full - 0x30CF) % 3, 0))
        {
            full + 1
        } else {
            return None;
        }
    } else if (0x30CF..=0x30DB).contains(&full) && matches!((full - 0x30CF) % 3, 0) {
        // mark は ﾞ か ﾟ だけ（呼び出し側が確かめている）。ここは ﾟ
        full + 2
    } else {
        return None;
    };
    char::from_u32(r)
}

/// 全角 → 半角。`flags` は [`ALNUM`]・[`SYMBOL`]・[`SPACE`]・[`KANA`] の組み合わせ。
pub fn to_hankaku(s: &str, flags: u32) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        let c = ch as u32;
        if (0xFF01..=0xFF5E).contains(&c) {
            let a = (c - 0xFEE0) as u8 as char;
            let alnum = a.is_ascii_alphanumeric();
            if (alnum && flags & ALNUM != 0) || (!alnum && flags & SYMBOL != 0) {
                out.push(a);
                continue;
            }
        } else if c == 0x3000 {
            if flags & SPACE != 0 {
                out.push(' ');
                continue;
            }
        } else if flags & KANA != 0 {
            if let Some(h) = half_kana(c) {
                out.push_str(&h);
                continue;
            }
        }
        out.push(ch);
    }
    out
}

/// 半角 → 全角。`flags` は [`to_hankaku`] と同じ。ｶﾞ のような 2 文字は 1 文字にまとめる。
pub fn to_zenkaku(s: &str, flags: u32) -> String {
    let chars: Vec<char> = s.chars().collect();
    let mut out = String::with_capacity(s.len() * 2);
    let mut i = 0;
    while i < chars.len() {
        let ch = chars[i];
        let c = ch as u32;
        i += 1;
        if (0x21..=0x7E).contains(&c) {
            let alnum = ch.is_ascii_alphanumeric();
            if (alnum && flags & ALNUM != 0) || (!alnum && flags & SYMBOL != 0) {
                out.push(char::from_u32(c + 0xFEE0).unwrap_or(ch));
                continue;
            }
        } else if ch == ' ' {
            if flags & SPACE != 0 {
                out.push('　');
                continue;
            }
        } else if flags & KANA != 0 && (0xFF61..=0xFF9D).contains(&c) {
            if let Some(&m) = chars.get(i) {
                if m == HALF_DAKUTEN || m == HALF_HANDAKUTEN {
                    if let Some(comb) = combine(ch, m) {
                        out.push(comb);
                        i += 1;
                        continue;
                    }
                }
            }
            if let Some(f) = full_of_half_at((c - 0xFF61) as usize) {
                out.push(f);
                continue;
            }
        } else if flags & KANA != 0 && ch == HALF_DAKUTEN {
            out.push('゛');
            continue;
        } else if flags & KANA != 0 && ch == HALF_HANDAKUTEN {
            out.push('゜');
            continue;
        }
        out.push(ch);
    }
    out
}

/// ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
pub fn hiragana_to_katakana(s: &str) -> String {
    s.chars().map(hira_to_kata).collect()
}

/// カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
pub fn katakana_to_hiragana(s: &str) -> String {
    s.chars()
        .map(|c| {
            let u = c as u32;
            if (0x30A1..=0x30F6).contains(&u) || u == 0x30FD || u == 0x30FE {
                char::from_u32(u - 0x60).unwrap_or(c)
            } else {
                c
            }
        })
        .collect()
}

pub(crate) fn hira_to_kata(c: char) -> char {
    let u = c as u32;
    if (0x3041..=0x3096).contains(&u) || u == 0x309D || u == 0x309E {
        char::from_u32(u + 0x60).unwrap_or(c)
    } else {
        c
    }
}
