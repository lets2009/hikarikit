//! ratio: 割合・伸び率（百分率・構成比・構成比の丸め合わせ・増減率・達成率・寄与度・時系列の前期比）と時系列（移動平均・累計・累計構成比・指数）。11 関数。
//!
//! 小数は共通の桁数にそろえた整数で計算し、浮動小数点は使わない。途中の値（分子 × 単位 × 10 の冪）は 64 ビットを超えるので多倍長 `Big` で計算する。
//! 依存: `bizcore::scaled`・`bizcore::Big`。
//! 手本: Python `python/hikarikit/ratio/rate.py`。設計書: `docs/analytics-design.md`・説明書: `docs/analytics.md`。

pub mod error_codes;
pub mod rate;
pub mod series;

use crate::bizcore::scaled::div_round;
use crate::bizcore::{Big, Res};

/// (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する（md != 0）。途中は 64 ビットを超えてよい
pub(crate) fn dec_ratio(mn: i128, sn: usize, md: i128, sd: usize, factor: i64, d: usize, mode: i32) -> Res<i64> {
    let mut num = mn * factor as i128;
    let mut den = md;
    if den < 0 {
        num = -num;
        den = -den;
    }
    div_round(&Big::from_i128(num), &Big::from_i128(den), d as i64 + sd as i64 - sn as i64, mode)
}
