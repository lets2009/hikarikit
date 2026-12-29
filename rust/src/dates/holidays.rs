use crate::com_error_detail::{Lit, Look};
use crate::dates::error_codes as ec;
use super::date::{Date, Weekday};
use super::error::DateError;

/// 対応する最初の年
pub const MIN_YEAR: i32 = 1955;
/// 対応する最後の年
pub const MAX_YEAR: i32 = 2099;

const FURIKAE_START: Date = Date::ymd(1973, 4, 12);
const KOKUMIN_START: Date = Date::ymd(1985, 12, 27);
const LAW_2007: Date = Date::ymd(2007, 1, 1);

// 日付の前後は 1955〜2099 年の近くだけなので、年の範囲外には出ない。
fn plus(d: Date, n: i64) -> Date {
    d.plus_days(n).unwrap_or(d)
}

/// 祝日・休日の名称。祝日でなければ `Ok(None)`。1955〜2099 年の外は RANGE。
///
/// 1955 年から内閣府の公表済みの年までは内閣府「国民の祝日」CSV と全日照合済み。
/// それより先は現行法と春分・秋分の近似式による予測。
/// 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
pub fn name_of(date: Date) -> Result<Option<&'static str>, DateError> {
    name_of_body(date).map_err(|e| e.look(crate::dates::error_codes::LOOK_HOLIDAYS_NAME_OF, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn name_of_body(date: Date) -> Result<Option<&'static str>, DateError> {
    check_range(date)?;
    if let Some(name) = national(date) {
        return Ok(Some(name));
    }
    // 振替休日
    if date >= plus(LAW_2007, 1) {
        let mut k = plus(date, -1);
        while national(k).is_some() {
            if k.weekday() == Weekday::Sunday && k >= LAW_2007 {
                return Ok(Some("休日"));
            }
            k = plus(k, -1);
        }
    }
    let prev = plus(date, -1);
    if prev >= FURIKAE_START
        && prev < LAW_2007
        && prev.weekday() == Weekday::Sunday
        && national(prev).is_some()
    {
        return Ok(Some("休日"));
    }
    // 国民の休日
    if date >= KOKUMIN_START
        && national(prev).is_some()
        && national(plus(date, 1)).is_some()
        && (date >= LAW_2007 || date.weekday() != Weekday::Sunday)
    {
        return Ok(Some("休日"));
    }
    Ok(None)
}

/// 祝日・休日なら true。1955〜2099 年の外は RANGE。
pub fn is_holiday(date: Date) -> Result<bool, DateError> {
    is_holiday_body(date).map_err(|e| e.look(crate::dates::error_codes::LOOK_HOLIDAYS_IS_HOLIDAY, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_holiday_body(date: Date) -> Result<bool, DateError> {
    Ok(name_of(date)?.is_some())
}

fn check_range(date: Date) -> Result<(), DateError> {
    if date.year() < MIN_YEAR || date.year() > MAX_YEAR {
        return Err(DateError::range(format!(
            "祝日は {}〜{} 年だけ扱えます",
            MIN_YEAR, MAX_YEAR
        )).with_code(ec::HOLIDAY_YEAR_OUT_OF_RANGE));
    }
    Ok(())
}

/// その月の第 n 月曜日の日
fn nth_monday(y: i32, m: u32, n: u32) -> u32 {
    let first = Date::ymd(y, m, 1);
    let w = (first.to_days() + 3).rem_euclid(7) as u32; // 月曜=0
    1 + (7 - w) % 7 + 7 * (n - 1)
}

/// 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
/// 式の小数を 100 万倍した整数で計算する。
pub(crate) fn vernal_equinox(y: i32) -> u32 {
    let y = i64::from(y);
    let v = if y <= 1979 {
        20_835_700 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1983) / 4)
    } else {
        20_843_100 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1980) / 4)
    };
    (v / 1_000_000) as u32
}

/// 秋分日
pub(crate) fn autumnal_equinox(y: i32) -> u32 {
    let y = i64::from(y);
    let v = if y <= 1979 {
        23_258_800 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1983) / 4)
    } else {
        23_248_800 + 242_194 * (y - 1980) - 1_000_000 * ((y - 1980) / 4)
    };
    (v / 1_000_000) as u32
}

/// 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は None
fn national(date: Date) -> Option<&'static str> {
    // 呼び出し側（name_of と前後の日の判定）は 1955〜2099 年の中だけで使う
    let y = date.year();
    let d = date.day();
    match date.month() {
        1 => {
            if d == 1 {
                return Some("元日");
            }
            let seijin = if y <= 1999 { d == 15 } else { d == nth_monday(y, 1, 2) };
            if seijin {
                return Some("成人の日");
            }
        }
        2 => {
            if d == 11 && y >= 1967 {
                return Some("建国記念の日");
            }
            if d == 23 && y >= 2020 {
                return Some("天皇誕生日");
            }
            if y == 1989 && d == 24 {
                return Some("大喪の礼");
            }
        }
        3 => {
            if d == vernal_equinox(y) {
                return Some("春分の日");
            }
        }
        4 => {
            if d == 29 {
                return Some(if y <= 1988 {
                    "天皇誕生日"
                } else if y <= 2006 {
                    "みどりの日"
                } else {
                    "昭和の日"
                });
            }
            if y == 1959 && d == 10 {
                return Some("結婚の儀");
            }
        }
        5 => {
            if d == 3 {
                return Some("憲法記念日");
            }
            if d == 4 && y >= 2007 {
                return Some("みどりの日");
            }
            if d == 5 {
                return Some("こどもの日");
            }
            if y == 2019 && d == 1 {
                return Some("休日（祝日扱い）");
            }
        }
        6 => {
            if y == 1993 && d == 9 {
                return Some("結婚の儀");
            }
        }
        7 => {
            if y == 2020 {
                return match d {
                    23 => Some("海の日"),
                    24 => Some("スポーツの日"),
                    _ => None,
                };
            }
            if y == 2021 {
                return match d {
                    22 => Some("海の日"),
                    23 => Some("スポーツの日"),
                    _ => None,
                };
            }
            if (1996..=2002).contains(&y) && d == 20 {
                return Some("海の日");
            }
            if y >= 2003 && d == nth_monday(y, 7, 3) {
                return Some("海の日");
            }
        }
        8 => {
            if y == 2020 {
                return if d == 10 { Some("山の日") } else { None };
            }
            if y == 2021 {
                return if d == 8 { Some("山の日") } else { None };
            }
            if y >= 2016 && d == 11 {
                return Some("山の日");
            }
        }
        9 => {
            if d == autumnal_equinox(y) {
                return Some("秋分の日");
            }
            if (1966..=2002).contains(&y) && d == 15 {
                return Some("敬老の日");
            }
            if y >= 2003 && d == nth_monday(y, 9, 3) {
                return Some("敬老の日");
            }
        }
        10 => {
            if y == 2020 || y == 2021 {
                return None; // 五輪の年は 7 月へ移動
            }
            if (1966..=1999).contains(&y) && d == 10 {
                return Some("体育の日");
            }
            if y >= 2000 && d == nth_monday(y, 10, 2) {
                return Some(if y <= 2018 {
                    "体育の日"
                } else if y == 2019 {
                    "体育の日（スポーツの日）"
                } else {
                    "スポーツの日"
                });
            }
            if y == 2019 && d == 22 {
                return Some("休日（祝日扱い）");
            }
        }
        11 => {
            if d == 3 {
                return Some("文化の日");
            }
            if d == 23 {
                return Some("勤労感謝の日");
            }
            if y == 1990 && d == 12 {
                return Some("即位礼正殿の儀");
            }
        }
        12 if d == 23 && (1989..=2018).contains(&y) => return Some("天皇誕生日"),
        _ => {}
    }
    None
}
