//! バイナリ（COMP。`decimal_format.binary.*`）。

use crate::com_error_detail::{Bytes, Look};
use crate::bizcore::error_codes as bec;
use crate::decimal_format::error_codes as ec;
use super::*;
use crate::bizcore::{check_long_arg, parse_err};

fn bin_size(digits: usize, table: i64) -> usize {
    if table == 0 {
        // 2-4-8（GnuCOBOL の ibm-strict と同じ）
        return match digits {
            0..=4 => 2,
            5..=9 => 4,
            _ => 8,
        };
    }
    // 1-2-4-8（GnuCOBOL の既定）
    match digits {
        0..=2 => 1,
        3..=4 => 2,
        5..=9 => 4,
        _ => 8,
    }
}

/// 桁数 → バイト数
pub fn size(digits: i64, table: i64) -> Res<i64> {
    size_body(digits, table)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_BINARY_SIZE, &[&digits, &table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn size_body(digits: i64, table: i64) -> Res<i64> {
    check_enum(table, 2)?;
    let digits = check_digits(digits)?;
    Ok(bin_size(digits, table) as i64)
}

/// 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・
/// 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）
pub fn encode(value: i64, digits: i64, signed: bool, endian: i64, table: i64, overflow: i64) -> Res<Vec<u8>> {
    encode_body(value, digits, signed, endian, table, overflow)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_BINARY_ENCODE, &[&value, &digits, &signed, &endian, &table, &overflow]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(value: i64, digits: i64, signed: bool, endian: i64, table: i64, overflow: i64) -> Res<Vec<u8>> {
    check_enum(endian, 2)?;
    check_enum(table, 2)?;
    check_enum(overflow, 3)?;
    check_long_arg(value)?;
    let digits = check_digits(digits)?;
    let size = bin_size(digits, table);
    let v: u64 = if overflow == 2 {
        value as u64
    } else {
        let (a, neg) = store_magnitude(value, digits, signed, overflow)?;
        (if neg { -a } else { a }) as u64
    };
    let mut out = vec![0u8; size];
    for i in 0..size {
        let b = (v >> (8 * i)) as u8;
        if endian == 0 {
            out[size - 1 - i] = b;
        } else {
            out[i] = b;
        }
    }
    Ok(out)
}

/// バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE
pub fn decode(data: &[u8], digits: i64, signed: bool, endian: i64, table: i64, check: bool) -> Res<i64> {
    decode_body(data, digits, signed, endian, table, check)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_BINARY_DECODE, &[&Bytes(data), &digits, &signed, &endian, &table, &check]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8], digits: i64, signed: bool, endian: i64, table: i64, check: bool) -> Res<i64> {
    check_enum(endian, 2)?;
    check_enum(table, 2)?;
    let digits = check_digits(digits)?;
    let size = bin_size(digits, table);
    if data.len() != size {
        return Err(parse_err("バイト数が合いません").with_code(ec::BYTE_LENGTH_MISMATCH));
    }
    let mut u: u64 = 0;
    for i in 0..size {
        let b = if endian == 0 { data[i] } else { data[size - 1 - i] };
        u = (u << 8) | b as u64;
    }
    let v: i64 = if size == 8 {
        if signed {
            let v = u as i64;
            if v == i64::MIN {
                return Err(range_msg("64 ビットに入りません").with_code(bec::INT64_OVERFLOW));
            }
            v
        } else {
            if u > i64::MAX as u64 {
                return Err(range_msg("64 ビットに入りません").with_code(bec::INT64_OVERFLOW));
            }
            u as i64
        }
    } else {
        let mut v = u as i64;
        if signed && u >= 1u64 << (size * 8 - 1) {
            v -= 1i64 << (size * 8);
        }
        v
    };
    if check && v.abs() >= pow10(digits) {
        return Err(range_msg("PICTURE の桁数に収まりません").with_code(ec::PICTURE_OVERFLOW));
    }
    Ok(v)
}
