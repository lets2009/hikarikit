use crate::com_error_detail::{Lit, Look};
use crate::dates::error_codes as ec;
use super::date::Date;
use super::error::DateError;

/// 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
/// 基準日が生年月日より前なら INVALID。
pub fn age(birth: Date, on: Date) -> Result<i32, DateError> {
    age_body(birth, on).map_err(|e| e.look(crate::dates::error_codes::LOOK_AGES_AGE, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn age_body(birth: Date, on: Date) -> Result<i32, DateError> {
    if on < birth {
        return Err(DateError::invalid("基準日が生年月日より前です").with_code(ec::BASE_BEFORE_BIRTH));
    }
    let mut age = on.year() - birth.year();
    if on.month() * 100 + on.day() < birth.month() * 100 + birth.day() {
        age -= 1;
    }
    Ok(age)
}

/// 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる。
pub fn school_entry_year(birth: Date) -> i32 {
    let md = birth.month() * 100 + birth.day();
    if md <= 401 {
        birth.year() + 6
    } else {
        birth.year() + 7
    }
}
