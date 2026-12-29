//! 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
//!
//! `is_valid_*` は形式の検査だけ（実在するかは分からない）。不正な入力は false。
//! `*_check_digit` は不正な入力に [`NumberError`]。

use crate::com_error_detail::Look;
use crate::number::error_codes as ec;
use super::{is_digits, NumberError};

const PREFECTURES: [&str; 47] = [
    "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
    "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
    "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
    "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
    "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県",
];
const SCHOOL_KINDS: &str = "A1A2B1C1C2D1D2E1F1F2G1H1H2";

fn digit(b: u8) -> u32 {
    u32::from(b - b'0')
}

// ---- 都道府県コード ---------------------------------------------------

/// 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら `None`。
pub fn prefecture_name(code: &str) -> Option<&'static str> {
    if !is_digits(code, Some(2)) {
        return None;
    }
    let n: usize = code.parse().ok()?;
    if (1..=47).contains(&n) {
        Some(PREFECTURES[n - 1])
    } else {
        None
    }
}

// ---- 全国地方公共団体コード -------------------------------------------

/// 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。
/// `body` は第 1〜5 桁。
pub fn local_government_code_check_digit(body: &str) -> Result<u32, NumberError> {
    local_government_code_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn local_government_code_check_digit_body(body: &str) -> Result<u32, NumberError> {
    if !is_digits(body, Some(5)) {
        return Err(NumberError::new("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください").with_code(ec::BAD_PUBLIC_CODE_BODY));
    }
    let w = [6, 5, 4, 3, 2];
    let sum: u32 = body.bytes().zip(w).map(|(b, w)| digit(b) * w).sum();
    Ok((11 - sum % 11) % 10)
}

/// 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
pub fn is_valid_local_government_code(code: &str) -> bool {
    if !is_digits(code, Some(6)) || prefecture_name(&code[..2]).is_none() {
        return false;
    }
    local_government_code_check_digit(&code[..5]).is_ok_and(|d| d == digit(code.as_bytes()[5]))
}

// ---- 学校コード -------------------------------------------------------

/// 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
/// 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
/// `body` は先頭 12 桁（例 `"B14821234567"`）。
pub fn school_code_check_digit(body: &str) -> Result<u32, NumberError> {
    school_code_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn school_code_check_digit_body(body: &str) -> Result<u32, NumberError> {
    let b = body.as_bytes();
    if b.len() != 12 || !(b'A'..=b'H').contains(&b[0]) || !is_digits(&body[1..], Some(11)) {
        return Err(NumberError::new("学校コードの先頭 12 桁が不正です").with_code(ec::BAD_PUBLIC_CODE_BODY));
    }
    Ok(school_cd(b, true))
}

/// 学校コード（13 桁）として正しいか（文部科学省の資料どおりの計算だけを正しいとする）
pub fn is_valid_school_code(code: &str) -> bool {
    is_valid_school_code_lenient(code, false)
}

/// 学校コード（13 桁）として正しいか。
///
/// `lenient` が true なら「積の桁を足さない計算」の検査数字も正しいとする。
/// 文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
pub fn is_valid_school_code_lenient(code: &str, lenient: bool) -> bool {
    if !code.is_ascii() || code.len() != 13 || !school_body_ok(&code.as_bytes()[..12]) {
        return false;
    }
    let c = code.as_bytes()[12];
    if !c.is_ascii_digit() {
        return false;
    }
    let cd = digit(c);
    let b = code.as_bytes();
    cd == school_cd(b, true) || (lenient && cd == school_cd(b, false))
}

/// 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
fn school_body_ok(b: &[u8]) -> bool {
    // 呼び出し側が ASCII の 12 バイトに絞っている
    let kind = std::str::from_utf8(&b[..2]).unwrap_or("");
    match SCHOOL_KINDS.find(kind) {
        Some(k) if k % 2 == 0 => {}
        _ => return false,
    }
    let pref = std::str::from_utf8(&b[2..4]).unwrap_or("");
    if prefecture_name(pref).is_none() {
        return false;
    }
    if !(b'1'..=b'3').contains(&b[4]) {
        return false;
    }
    b[5..12].iter().all(u8::is_ascii_digit) && b[5] != b'0'
}

/// 先頭 12 文字から検査数字を計算する（`split` が false なら積の桁を足さない）
fn school_cd(code: &[u8], split: bool) -> u32 {
    let first = u32::from(code[0] - b'A') + 1;
    let mut digits = vec![first / 10, first % 10];
    digits.extend(code[1..12].iter().map(|&b| digit(b)));
    let mut sum = 0;
    for (i, d) in digits.iter().enumerate() {
        let p = d * if i % 2 == 0 { 1 } else { 2 };
        sum += if split { p / 10 + p % 10 } else { p };
    }
    (10 - sum % 10) % 10
}

// ---- 保険者番号 -------------------------------------------------------

/// 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
/// `body` は検証番号を除いた 7 桁（国民健康保険は 5 桁）。
pub fn insurer_number_check_digit(body: &str) -> Result<u32, NumberError> {
    insurer_number_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn insurer_number_check_digit_body(body: &str) -> Result<u32, NumberError> {
    if !is_digits(body, Some(7)) && !is_digits(body, Some(5)) {
        return Err(NumberError::new("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください").with_code(ec::BAD_PUBLIC_CODE_BODY));
    }
    let b = body.as_bytes();
    let mut sum = 0;
    for n in 1..=b.len() {
        let p = digit(b[b.len() - n]) * if n % 2 == 1 { 2 } else { 1 };
        sum += p / 10 + p % 10;
    }
    Ok((10 - sum % 10) % 10)
}

/// 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
pub fn is_valid_insurer_number(code: &str) -> bool {
    if !is_digits(code, Some(8)) && !is_digits(code, Some(6)) {
        return false;
    }
    let n = code.len();
    insurer_number_check_digit(&code[..n - 1]).is_ok_and(|d| d == digit(code.as_bytes()[n - 1]))
}
