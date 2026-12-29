use crate::com_error_detail::{Lit, Look};
use crate::com_error_codes as com;
use crate::dates::error_codes as ec;
use super::date::{days_in_month, Date};
use super::era::Era;
use super::error::DateError;

/// 書式
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Style {
    /// 令和元年5月1日
    Kanji,
    /// 令和1年5月1日
    KanjiNum,
    /// R1.5.1
    Alpha,
    /// R01.05.01
    AlphaPad,
}

crate::com_error_detail::shape_enum!(Style);

/// 扱う最初の日（1873-01-01）
pub const MIN_DATE: Date = Date::ymd(1873, 1, 1);

const SHORT_KANJI: [char; 5] = ['明', '大', '昭', '平', '令'];

/// 日付の元号。1873-01-01 より前は RANGE。
pub fn era_of(date: Date) -> Result<Era, DateError> {
    if date < MIN_DATE {
        return Err(DateError::range("1873-01-01 より前は扱えません").with_code(ec::WAREKI_OUT_OF_RANGE));
    }
    for e in Era::ALL.iter().rev() {
        if date >= e.start() {
            return Ok(*e);
        }
    }
    unreachable!("MIN_DATE 以降は必ずどれかの元号に入る") // 元号の表の更新に備えた守り
}

/// 和暦の年（元年は 1）
pub fn era_year(date: Date) -> Result<i32, DateError> {
    Ok(date.year() - era_of(date)?.start().year() + 1)
}

/// 元号・和暦年・月・日 → 日付。
/// その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
pub fn to_date(era: Era, era_year: i32, month: u32, day: u32) -> Result<Date, DateError> {
    if era_year < 1 || era_year > 9999 - era.start().year() + 1 {
        return Err(DateError::invalid("和暦の年が不正です").with_code(ec::BAD_ERA_YEAR));
    }
    let y = era.start().year() + era_year - 1;
    if !(1..=12).contains(&month) || day < 1 || day > days_in_month(y, month) {
        return Err(DateError::invalid("存在しない日付です").with_code(com::NO_SUCH_DATE));
    }
    let d = Date::new(y, month, day)?;
    if d < MIN_DATE {
        return Err(DateError::range("1873-01-01 より前は扱えません").with_code(ec::WAREKI_OUT_OF_RANGE));
    }
    if era_of(d)? != era {
        return Err(DateError::invalid(format!("{}の期間外です", era.kanji())).with_code(ec::OUTSIDE_ERA));
    }
    Ok(d)
}

/// 和暦の文字列にする
pub fn format_style(date: Date, style: Style) -> Result<String, DateError> {
    format_style_body(date, style)
        .map_err(|e| e.look(crate::dates::error_codes::LOOK_WAREKI_FORMAT, &[&Lit("日付"), &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_style_body(date: Date, style: Style) -> Result<String, DateError> {
    let era = era_of(date)?;
    let ey = era_year(date)?;
    let m = date.month();
    let d = date.day();
    Ok(match style {
        Style::Kanji => {
            let y = if ey == 1 {
                "元".to_string()
            } else {
                ey.to_string()
            };
            format!("{}{}年{}月{}日", era.kanji(), y, m, d)
        }
        Style::KanjiNum => format!("{}{}年{}月{}日", era.kanji(), ey, m, d),
        Style::Alpha => format!("{}{}.{}.{}", era.letter(), ey, m, d),
        Style::AlphaPad => format!("{}{:02}.{:02}.{:02}", era.letter(), ey, m, d),
    })
}

/// [`Style::Kanji`] で文字列にする
pub fn format(date: Date) -> Result<String, DateError> {
    format_body(date).map_err(|e| e.look(crate::dates::error_codes::LOOK_WAREKI_FORMAT, &[&Lit("日付"), &Lit("値なし")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_body(date: Date) -> Result<String, DateError> {
    format_style(date, Style::Kanji)
}

/// 和暦の文字列を読む。
///
/// ```text
/// 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
/// R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
/// ```
///
/// 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
pub fn parse(text: &str) -> Result<Date, DateError> {
    parse_body(text).map_err(|e| e.look(crate::dates::error_codes::LOOK_WAREKI_PARSE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str) -> Result<Date, DateError> {
    let mut s = normalize(text);
    if s.len() == 7 && ('1'..='5').contains(&s[0]) && s.iter().all(|c| c.is_ascii_digit()) {
        // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
        let e = Era::ALL[s[0] as usize - '1' as usize];
        s = vec![e.letter(), s[1], s[2], '.', s[3], s[4], '.', s[5], s[6]];
    }
    let mut pos = 0usize;

    let mut era: Option<Era> = None;
    for e in Era::ALL {
        let k: Vec<char> = e.kanji().chars().collect();
        if s.len() >= k.len() && s[..k.len()] == k[..] {
            era = Some(e);
            pos = k.len();
            break;
        }
    }
    if era.is_none() {
        for (i, e) in Era::ALL.iter().enumerate() {
            if s.first() == Some(&SHORT_KANJI[i]) {
                era = Some(*e);
                pos = 1;
            }
        }
    }
    if era.is_none() {
        if let Some(&c0) = s.first() {
            if c0.is_ascii() {
                let c = c0.to_ascii_uppercase();
                for e in Era::ALL {
                    if c == e.letter() {
                        era = Some(e);
                        pos = 1;
                        break;
                    }
                }
            }
        }
    }
    let era = era.ok_or_else(parse_error)?;

    let ey = if s.get(pos) == Some(&'元') {
        pos += 1;
        1
    } else {
        read_number(&s, &mut pos)?
    };
    let sep1 = read_separator(&s, &mut pos, '年');
    if sep1 == 0 {
        return Err(parse_error());
    }
    let m = read_number(&s, &mut pos)?;
    let sep2 = read_separator(&s, &mut pos, '月');
    if sep2 == 0 || sep1 != sep2 {
        return Err(parse_error());
    }
    let d = read_number(&s, &mut pos)?;
    if sep1 == 1 && s.get(pos) == Some(&'日') {
        pos += 1;
    }
    if pos != s.len() {
        return Err(parse_error());
    }
    to_date(era, ey as i32, m, d)
}

/// 全角英数記号→半角、空白を除く
fn normalize(text: &str) -> Vec<char> {
    let mut v = Vec::with_capacity(text.len());
    for c in text.chars() {
        if matches!(c, ' ' | '\t' | '\r' | '\n' | '　') {
            continue;
        }
        if ('！'..='～').contains(&c) {
            v.push(char::from_u32(c as u32 - 0xFF01 + 0x21).unwrap_or(c));
        } else {
            v.push(c);
        }
    }
    v
}

fn read_number(s: &[char], pos: &mut usize) -> Result<u32, DateError> {
    let mut p = *pos;
    let mut v = 0u32;
    let mut n = 0;
    while p < s.len() && s[p].is_ascii_digit() {
        if n >= 4 {
            return Err(parse_error());
        }
        v = v * 10 + (s[p] as u32 - '0' as u32);
        p += 1;
        n += 1;
    }
    if n == 0 {
        return Err(parse_error());
    }
    *pos = p;
    Ok(v)
}

/// 1=漢字, 2=記号, 0=なし
fn read_separator(s: &[char], pos: &mut usize, kanji: char) -> u8 {
    match s.get(*pos) {
        None => 0,
        Some(&c) if c == kanji => {
            *pos += 1;
            1
        }
        Some('.') | Some('/') | Some('-') => {
            *pos += 1;
            2
        }
        _ => 0,
    }
}

fn parse_error() -> DateError {
    DateError::parse("和暦として読めません").with_code(ec::WAREKI_UNREADABLE)
}
