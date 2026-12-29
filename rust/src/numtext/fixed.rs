//! 固定小数の桁数を変える（`numtext.fixed.*`）。

use crate::com_error_detail::Look;
use crate::numtext::error_codes as ec;
use super::core::*;
use crate::bizcore::{check_long_arg, invalid, muldiv_limit, range_msg, round_div, Res};

/// 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE
pub fn rescale(value: i64, from_scale: i64, to_scale: i64, rounding: i64) -> Res<i64> {
    rescale_body(value, from_scale, to_scale, rounding)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FIXED_RESCALE, &[&value, &from_scale, &to_scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn rescale_body(value: i64, from_scale: i64, to_scale: i64, rounding: i64) -> Res<i64> {
    let mode = round_mode(rounding)?;
    check_long_arg(value)?;
    if !(0..=18).contains(&from_scale) || !(0..=18).contains(&to_scale) {
        return Err(invalid("小数点以下の桁数が 0〜18 の外です").with_code(ec::SCALE_OUT_OF_RANGE));
    }
    if value.abs() >= FIXED_LIMIT {
        return Err(range_msg("値が範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    if to_scale >= from_scale {
        return muldiv_limit(value, pow10(to_scale - from_scale), 1, mode, FIXED_LIMIT - 1)
            .map_err(|_| range_msg("結果が範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    // 桁を減らす結果の絶対値は元の値以下なので、範囲の外にはならない
    round_div(value, pow10(from_scale - to_scale), mode)
}
